![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/opencode-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/opencode-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/opencode-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/opencode-debian)

<h1>
   <p align="center">
     <a href="https://opencode.ai"><img src="https://github.com/dariogriffo/opencode-debian/blob/main/opencode-logo.svg" alt="OpenCode Logo" width="128" style="margin-right: 20px"></a>
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/opencode-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>OpenCode for Debian
   </p>
</h1>
<p align="center">
 OpenCode, the open source AI coding agent: the desktop app and the terminal agent.
</p>

# OpenCode for Debian

This repository contains build scripts to produce the _unofficial_ Debian packages
(.deb) for [OpenCode](https://github.com/anomalyco/opencode) hosted at [deb.griffo.io](https://deb.griffo.io)

One release builds two packages, using upstream's own names:

| Package | Command | What it is | Built from |
|---|---|---|---|
| `opencode` | `opencode` | The OpenCode **desktop app** | upstream's `opencode-desktop-linux-<arch>.deb`, repackaged |
| `opencode-cli` | `opencode-cli` | The OpenCode **terminal agent** (TUI, `run`, `serve`) | upstream's `opencode-linux-<arch>.tar.gz` |

- Upstream's desktop `.deb` is itself called `opencode` and owns `/usr/bin/opencode`
  (the desktop app). It bundles the terminal agent at
  `/usr/share/opencode/opencode-cli`, which is not on PATH. This package keeps that
  layout and upstream's maintainer scripts (an AppArmor profile for the built-in
  browser engine, desktop database and icon cache) unchanged; only the control data
  is ours. Installing it **replaces an `opencode` package installed from upstream's
  GitHub releases** (same package name, newer version `<ver>-<build>~griffo`).
- `opencode-cli` installs only `/usr/bin/opencode-cli`, the name upstream gives the
  same binary inside its desktop package, plus its doc directory. The two packages
  share no files and install side by side, in either order.
- Want the terminal agent as `opencode`? Without the desktop app installed, add
  `alias opencode=opencode-cli` to your shell, or link it into `~/.local/bin`.
  With the desktop app installed, `opencode` is the desktop app.

Currently supported distros (one package per architecture for all of them):
- Debian: Bookworm (12), Trixie (13), Forky (14), Sid
- Ubuntu: Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking

Supported architectures:
- amd64 (x86_64)
- arm64 (aarch64)

Upstream only publishes Linux builds for these two architectures, so there are no
i386, armhf or riscv64 packages. The desktop app needs glibc 2.30 and the terminal
agent glibc 2.17, so both run on every suite above.

Both binaries are checked against upstream's `SHA256SUMS` before packaging
(upstream publishes checksums, no signatures).

### Updates

Updates come through apt. The terminal agent cannot update an apt install
(`opencode-cli upgrade` reports that it can't detect the installation method), but it
may still tell you a new version exists. The desktop app's updater detects the `.deb`
and only offers a download link to upstream's own package; if you install that, apt
takes over again with the next release here. To silence both, set
`OPENCODE_DISABLE_AUTOUPDATE=1`, or put `"autoupdate": false` in
`~/.config/opencode/opencode.json` for the terminal agent.

### Downloads at runtime

The desktop app downloads its browser engine (Chromium-based, for the built-in
browser pane) and office engine into your home directory
(`~/.local/state/co.anomaly.opencode/`) on first use, checked against digests built
into the app. The terminal agent downloads `ripgrep` into its cache when it isn't
installed: `ripgrep` and `git` are recommended for that reason.

The desktop app renders with Vulkan when it can (`libvulkan1` and a Vulkan driver
are recommended) and falls back to a CPU renderer otherwise.

This is an unofficial community project to provide packages that are easy to
install on Debian and Ubuntu. If you're looking for the OpenCode source code, see
[OpenCode](https://github.com/anomalyco/opencode).

## Install/Update

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/opencode-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y opencode-cli   # the terminal agent, command: opencode-cli
sudo apt install -y opencode       # the desktop app, command: opencode
```

### Manual Installation

1. Download the .deb package for your architecture available on
   the [Releases](https://github.com/dariogriffo/opencode-debian/releases) page.
2. Install the downloaded .deb package.

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

```sh
./build_debian.sh <opencode_version> <build_version> <amd64|arm64|all>   # opencode (desktop)
./build_cli.sh    <opencode_version> <build_version> <amd64|arm64|all>   # opencode-cli
./build_src.sh    <opencode_version> <build_version>                     # source package (both)
# or all three: ./build.sh 2.6.7 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64)

## Disclaimer

- This repo is not open for issues related to OpenCode. This repo is only for _unofficial_ Debian packaging.
