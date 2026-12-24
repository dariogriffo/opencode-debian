#!/bin/bash
# Builds opencode-cli: OpenCode's terminal agent, from upstream's
# opencode-linux-{x64,arm64}.tar.gz. Upstream's desktop .deb (the opencode
# package, build_debian.sh) owns /usr/bin/opencode and bundles this same
# binary as /usr/share/opencode/opencode-cli, so this package installs it as
# /usr/bin/opencode-cli only: the two packages share no file.
set -euo pipefail

opencode_VERSION=${1:-}
BUILD_VERSION=${2:-}
ARCH=${3:-amd64}

if [ -z "$opencode_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <opencode_version> <build_version> [architecture]"
    echo "Example: $0 2.6.7 1 all"
    exit 1
fi

# x64 and x64-baseline are byte-identical (one Bun build, glibc 2.17 floor)
get_cli_release() {
    case "$1" in
        amd64) echo "opencode-linux-x64" ;;
        arm64) echo "opencode-linux-arm64" ;;
        *) echo "" ;;
    esac
}

build_cli() {
    local build_arch=$1
    local release
    release=$(get_cli_release "$build_arch")
    if [ -z "$release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        return 1
    fi

    rm -rf "$release" "$release.tar.gz" SHA256SUMS
    local base="https://github.com/anomalyco/opencode/releases/download/v${opencode_VERSION}"
    if ! wget -q "$base/$release.tar.gz" || ! wget -q "$base/SHA256SUMS"; then
        echo "❌ Failed to download $release.tar.gz or SHA256SUMS"
        return 1
    fi
    if ! grep -E "  ${release}\.tar\.gz\$" SHA256SUMS | sha256sum -c -; then
        echo "❌ $release.tar.gz does not match upstream's SHA256SUMS"
        return 1
    fi
    rm -f SHA256SUMS

    # Flat tarball: a single opencode binary at the top level
    mkdir -p "$release"
    tar -xzf "$release.tar.gz" -C "$release"
    rm -f "$release.tar.gz"
    if [ ! -f "$release/opencode" ]; then
        echo "❌ Unexpected tarball layout: $release/opencode not found"
        return 1
    fi
    # The Depends line promises glibc 2.17: fail if upstream raised the floor
    floor=$(readelf --dyn-syms -W "$release/opencode" | grep -oE 'GLIBC_[0-9.]+' | sort -uV | tail -1)
    if [ "$(printf '%s\nGLIBC_2.17\n' "$floor" | sort -V | tail -1)" != "GLIBC_2.17" ]; then
        echo "❌ glibc floor of $release/opencode is $floor, above 2.17"
        return 1
    fi

    local FULL_VERSION="${opencode_VERSION}-${BUILD_VERSION}~griffo_${build_arch}"
    docker build . -f Dockerfile.cli -t "opencode-cli-$build_arch" \
      --build-arg opencode_VERSION="$opencode_VERSION" \
      --build-arg BUILD_VERSION="$BUILD_VERSION" \
      --build-arg FULL_VERSION="$FULL_VERSION" \
      --build-arg ARCH="$build_arch" \
      --build-arg CLI_RELEASE="$release"
    id="$(docker create "opencode-cli-$build_arch")"
    docker cp "$id:/opencode-cli_$FULL_VERSION.deb" - | tar -x
    docker rm "$id" > /dev/null

    rm -rf "$release"
    echo "✅ opencode-cli_$FULL_VERSION.deb"
}

if [ "$ARCH" = "all" ]; then
    for a in amd64 arm64; do build_cli "$a"; done
else
    build_cli "$ARCH"
fi
