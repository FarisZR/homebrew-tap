# FarisZR Homebrew tap

Homebrew packages for projects maintained by [FarisZR](https://github.com/FarisZR).

## Setup

Requires [Homebrew](https://brew.sh) 6 or newer. Current packages support Linux
x86_64 and ARM64.

```bash
brew update
brew tap fariszr/tap
brew trust fariszr/tap
```

## Install

Install the packages you want:

```bash
brew install --cask knocker-cli
brew install --cask komodo-agentic-cli
brew install --cask whisper-stt-gnome-extension
brew install --cask knocker-gnome
brew install --cask jabra-gnome-integration
brew install --cask selo-cli
brew install --cask selo-gnome
```

| Package | Command | Project and usage |
| --- | --- | --- |
| `knocker-cli` | `knocker` | [Knocker CLI](https://github.com/FarisZR/knocker-cli) |
| `komodo-agentic-cli` | `km` | [Komodo Agentic CLI](https://github.com/FarisZR/komodo-agentic-cli/blob/agentic-cli/bin/cli/README.md) |
| `whisper-stt-gnome-extension` | GNOME dictation shortcut | [Whisper STT GNOME Extension](https://github.com/FarisZR/whisper-stt-gnome-extension) |
| `jabra-gnome-integration` | Jabra headset integration | [Jabra GNOME Integration](https://github.com/FarisZR/jabra-gnome-integration) |
| `knocker-gnome` | Stable GNOME Quick Settings | [Knocker GNOME Extension](https://github.com/FarisZR/knocker-gnome) |
| `knocker-gnome@main` | Latest main commit | [Development prerelease](https://github.com/FarisZR/knocker-gnome/releases/tag/%40main) |
| `selo-cli` | `selo` | [Selo](https://github.com/FarisZR/selo) headless CLI & service |
| `selo-gnome` | `selo-app`, GNOME integration | [Selo](https://github.com/FarisZR/selo) GNOME Quick Settings, app & Files menu |

The dictation extension requires GNOME Shell 49, 50 or 51. It installs into
`~/.local/share/gnome-shell/extensions/whisper-stt@fariszr.com` for the user
running Homebrew. Install your distribution's GStreamer tools/plugins (including
PulseAudio), curl, and `canberra-gtk-play` for sounds. Log out and back in, then run:

```bash
gnome-extensions enable whisper-stt@fariszr.com
gnome-extensions prefs whisper-stt@fariszr.com
```

Configure your speech-to-text endpoint in preferences. The package uses rolling
builds identified by full Git commit hashes. If the extension is already installed
manually, move its directory out of the way before installing the cask. Homebrew
manages that directory through installation, upgrades, and uninstall.

The Knocker extension supports GNOME Shell 48–51 and installs into
`~/.local/share/gnome-shell/extensions/Knocker@fariszr.com`. It requires a configured
`knocker.service` user unit; installing the extension does not change the service.
After installation, log out/in and run `gnome-extensions enable Knocker@fariszr.com`.
Use `gnome-extensions prefs Knocker@fariszr.com` for extension preferences. Back up
any existing manual extension directory before the first cask installation.
The default `knocker-gnome` package tracks the latest tagged stable release.
For the latest main commit, use `brew install --cask knocker-gnome@main` instead.
That channel follows the GitHub `@main` prerelease and pins immutable commit assets.
The two casks conflict because they own the same extension directory. Uninstall the
installed cask before switching; preferences and knocker.service are preserved.
Both channels synchronize automatically.

Jabra Integration supports GNOME Shell 48–51. It tracks the latest successful
main commit with immutable, checksum-verified rolling builds. Install
[jabridge](https://github.com/Watchdog0x/jabridge) and run `jabridge setup` first.
Back up an existing manual installation before installing the cask, then log out
and back in and run `gnome-extensions enable jabra-integration@fariszr.com`.
See the project README for GSettings commands; there is no preferences window.

Selo is split into two packages so headless servers and agents can run the CLI
without desktop files:

- `selo-cli` installs the `selo` binary, the `selo.service` systemd user unit,
  and its D-Bus activation file. Enable the service once with:

  ```bash
  systemctl --user daemon-reload
  systemctl --user enable --now selo.service
  ```

  On headless servers, keep it running after logout with
  `loginctl enable-linger "$USER"`. Upgrading restarts `selo.service`
  automatically when it is already running.

- `selo-gnome` (optional) installs the GTK 4 / libadwaita `selo-app` window, the
  GNOME Shell Quick Settings extension (GNOME Shell 48–51), and the Files
  ("Send to") context menu. Enable the extension once with:

  ```bash
  gnome-extensions enable selo@fariszr.github.io
  ```

  For the Files context menu, install your distribution's `nautilus-python`
  package and restart Files (`nautilus -q`).

## Update

```bash
brew update
brew upgrade
```

This upgrades your installed Homebrew packages.
After upgrading either GNOME extension, log out and back in to load the new build.
