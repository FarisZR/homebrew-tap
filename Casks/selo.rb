cask "selo" do
  name "Selo"
  desc "Send files between your paired devices"
  homepage "https://github.com/FarisZR/selo"

  on_macos do
    version "0.12.0"
    sha256 "1491c3c820f05974d9c29aebb9c0d37e7ab05d4c955db7680e484c994fc33947"
    url "https://github.com/FarisZR/selo/releases/download/v0.12.0/Selo-macOS.dmg"

    auto_updates true
    depends_on macos: :sonoma

    app "Selo.app"
    binary "#{appdir}/Selo.app/Contents/Helpers/selo"
  end

  on_linux do
    arch arm: "arm64", intel: "x86_64"

    version "0.12.0"
    sha256 arm64_linux:  "7f1b78f5307be5a81e067830ba5f1ab01a8315724d16c617be2db5bda8d1c33b",
           x86_64_linux: "3c9d876a5caee4a51a71aa40f006f4027ffc75b1a47739aeaba06b7a21c230ee"

    url "https://github.com/FarisZR/selo/releases/download/v0.12.0/selo-cli-linux-#{arch}.tar.gz"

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
end
