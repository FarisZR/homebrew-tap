cask "selo" do
  name "Selo"
  desc "Send files between your paired devices"
  homepage "https://github.com/FarisZR/selo"

  depends_on :linux

  arch arm: "arm64", intel: "x86_64"

  version "0.8.0"
  sha256 arm64_linux:  "ffd25bf63e0dc5550110e845473ae7fd538f366325d20ebd4a77b210eb7b9816",
         x86_64_linux: "a7f55534df91f2ef92e6ffca8d9a3f5e2145b174c0ff0eb9619ad818b9e0b949"

  url "https://github.com/FarisZR/selo/releases/download/v0.8.0/selo-cli-linux-#{arch}.tar.gz"

  binary "selo"
  artifact "data/io.github.fariszr.Selo.service",
           target: "~/.local/share/dbus-1/services/io.github.fariszr.Selo.service"
  artifact "data/io.github.fariszr.Selo.Control.service",
           target: "~/.local/share/dbus-1/services/io.github.fariszr.Selo.Control.service"
  artifact "data/selo.service",
           target: "~/.config/systemd/user/selo.service"

  preflight_steps do
    inreplace "data/selo.service", "/usr/bin/selo", "{{HOMEBREW_PREFIX}}/bin/selo"
    inreplace "data/io.github.fariszr.Selo.service", "/usr/bin/selo", "{{HOMEBREW_PREFIX}}/bin/selo"
    inreplace "data/io.github.fariszr.Selo.Control.service", "/usr/bin/selo", "{{HOMEBREW_PREFIX}}/bin/selo"
  end

  postflight_steps do
    unless_path_exists ".config/selo/service-disabled", base: :home do
      run "/bin/sh",
          args:           [
            "-c",
            'export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-${HOMEBREW_XDG_RUNTIME_DIR:-/run/user/$(id -u)}}"; ' \
            '[ -n "${DBUS_SESSION_BUS_ADDRESS:-$HOMEBREW_DBUS_SESSION_BUS_ADDRESS}" ] && ' \
            'export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-$HOMEBREW_DBUS_SESSION_BUS_ADDRESS}"; ' \
            'exec "{{HOMEBREW_PREFIX}}/bin/selo" service setup --quiet',
          ],
          writable_paths: ["~/.config/systemd/user", "~/.config/selo", "/run/user"],
          network_access: true,
          must_succeed:   false
    end
  end

  uninstall_preflight_steps do
    if_path_exists "bin/selo", base: :homebrew_prefix do
      run "/bin/sh",
          args:           [
            "-c",
            'export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-${HOMEBREW_XDG_RUNTIME_DIR:-/run/user/$(id -u)}}"; ' \
            '[ -n "${DBUS_SESSION_BUS_ADDRESS:-$HOMEBREW_DBUS_SESSION_BUS_ADDRESS}" ] && ' \
            'export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-$HOMEBREW_DBUS_SESSION_BUS_ADDRESS}"; ' \
            'exec "{{HOMEBREW_PREFIX}}/bin/selo" service teardown --quiet',
          ],
          writable_paths: ["~/.config/systemd/user", "/run/user"],
          network_access: true,
          must_succeed:   false,
          print_stderr:   false
    end
  end

  caveats <<~EOS
    The background service (selo.service) is set up and started automatically.
    Check or turn it off anytime with:
      selo service status
      selo service disable
    On a headless server, keep it running after logout with:
      loginctl enable-linger "$USER"
    Join your device network with:
      selo pair
    Get the GNOME app, Quick Settings and Files menu with Flatpak.
      https://github.com/FarisZR/selo#install-on-linux
  EOS
end
