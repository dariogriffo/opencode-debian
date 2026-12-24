<div align="center">

# OpenCode

**The open source AI coding agent.**

![GitHub Release](https://img.shields.io/github/v/release/anomalyco/opencode?display_name=tag&color=%23a6a)
![GitHub License](https://img.shields.io/github/license/anomalyco/opencode)

</div>

## About

OpenCode is an open source AI coding agent. It reads, edits and runs code in
your project and works with Anthropic, OpenAI, Google, local and many other
model providers.

These packages come from [deb.griffo.io](https://deb.griffo.io):

| Package | Command | What it is |
|---|---|---|
| `opencode` | `opencode` | The OpenCode desktop app (upstream's own `.deb`, repackaged). It bundles the terminal agent at `/usr/share/opencode/opencode-cli`, which is not on PATH. |
| `opencode-cli` | `opencode-cli` | The terminal agent (TUI, `run`, `serve`), from upstream's release tarball. Same binary as the one bundled in the desktop app. |

The two packages share no files and install side by side.

Updates come through apt. `opencode-cli upgrade` cannot update an apt
install, and the desktop app's updater only offers a download link. To turn
off the update notices, set `OPENCODE_DISABLE_AUTOUPDATE=1` (both), or
`"autoupdate": false` in `~/.config/opencode/opencode.json` (terminal agent).

**[Read the documentation](https://opencode.ai/docs)**
