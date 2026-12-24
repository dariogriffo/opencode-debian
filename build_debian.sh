#!/bin/bash
# Builds the opencode .deb (the OpenCode desktop app) for one or all
# architectures by repackaging upstream's own opencode-desktop .deb, which is
# also called opencode. Upstream's package name, file layout and maintainer
# scripts are kept; only the control data (Depends, version) is ours.
# The terminal agent is the opencode-cli package, built by build_cli.sh.

opencode_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$opencode_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <opencode_version> <build_version> [architecture]"
    echo "Example: $0 2.6.7 1 arm64"
    echo "Example: $0 2.6.7 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, all"
    exit 1
fi

# Function to map Debian architecture to upstream's desktop .deb asset name
get_opencode_release() {
    local arch=$1
    case "$arch" in
        "amd64"|"arm64")
            echo "opencode-desktop-linux-${arch}"
            ;;
        *)
            echo ""
            ;;
    esac
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local opencode_release

    opencode_release=$(get_opencode_release "$build_arch")
    if [ -z "$opencode_release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64"
        return 1
    fi

    echo "Building for architecture: $build_arch using $opencode_release"

    # Clean up any previous builds for this architecture
    rm -rf "$opencode_release" "${opencode_release}.ctl" || true
    rm -f "${opencode_release}.deb" SHA256SUMS || true

    # Download upstream's .deb and the release's SHA256SUMS
    local base="https://github.com/anomalyco/opencode/releases/download/v${opencode_VERSION}"
    if ! wget -q "${base}/${opencode_release}.deb" || ! wget -q "${base}/SHA256SUMS"; then
        echo "❌ Failed to download ${opencode_release}.deb or SHA256SUMS"
        return 1
    fi
    # Upstream publishes checksums, no signatures
    if ! grep -E "  ${opencode_release}\.deb\$" SHA256SUMS | sha256sum -c -; then
        echo "❌ ${opencode_release}.deb does not match upstream's SHA256SUMS"
        return 1
    fi
    rm -f SHA256SUMS

    # Upstream's own package must still be "opencode" for this arch, or this
    # repackage would no longer mean the same thing
    if [ "$(dpkg-deb -f "${opencode_release}.deb" Package)" != "opencode" ] \
        || [ "$(dpkg-deb -f "${opencode_release}.deb" Architecture)" != "$build_arch" ]; then
        echo "❌ ${opencode_release}.deb is not package opencode for $build_arch"
        return 1
    fi

    # Payload, plus upstream's maintainer scripts (apparmor profile for the
    # browser engine, desktop database and icon cache). A new or missing
    # control file stops the build so it gets reviewed by hand.
    dpkg-deb -x "${opencode_release}.deb" "$opencode_release"
    dpkg-deb -e "${opencode_release}.deb" "${opencode_release}.ctl"
    rm -f "${opencode_release}.deb"
    if [ "$(ls "${opencode_release}.ctl" | tr '\n' ' ')" != "control postinst postrm triggers " ]; then
        echo "❌ Upstream's control files changed: $(ls "${opencode_release}.ctl" | tr '\n' ' ')"
        return 1
    fi
    for f in usr/bin/opencode usr/share/opencode/opencode-cli usr/share/applications/ai.opencode.desktop.desktop; do
        if [ ! -f "$opencode_release/$f" ]; then
            echo "❌ Unexpected package layout: $opencode_release/$f not found"
            return 1
        fi
    done
    # The Depends below promise glibc 2.30: fail if upstream raised the floor
    floor=$(readelf --dyn-syms -W "$opencode_release/usr/bin/opencode" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1)
    if [ "$(printf '%s\nGLIBC_2.30\n' "$floor" | sort -V | tail -1)" != "GLIBC_2.30" ]; then
        echo "❌ glibc floor of usr/bin/opencode is $floor, above 2.30"
        return 1
    fi

    # One package for every suite, versioned <ver>-<build>~griffo: above
    # upstream's own <ver>, so apt takes over an upstream install.
    FULL_VERSION="$opencode_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "opencode-$build_arch" \
        --build-arg opencode_VERSION="$opencode_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg OPENCODE_RELEASE="$opencode_release"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "opencode-$build_arch")"
    if ! docker cp "$id:/opencode_$FULL_VERSION.deb" - > "./opencode_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./opencode_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # Clean up extracted directories
    rm -rf "$opencode_release" "${opencode_release}.ctl" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building opencode $opencode_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # All supported architectures (upstream publishes amd64 and arm64 .debs only)
    ARCHITECTURES=("amd64" "arm64")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la opencode_*.deb
else
    # Build for single architecture
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi
