cask "selo" do
  name "Selo"
  desc "Send files between your paired devices"
  homepage "https://github.com/FarisZR/selo"

  on_macos do
    version "0.11.0"
    sha256 "88e2dc296c03b1c38847dc5614e17dd8c7538c7501d196a82d39a0b45bcd1fc8"
    url "https://github.com/FarisZR/selo/releases/download/v0.11.0/Selo-macOS.dmg"

    auto_updates true
    depends_on macos: :sonoma

    app "Selo.app"
    binary "#{appdir}/Selo.app/Contents/Helpers/selo"
  end

  on_linux do
    arch arm: "arm64", intel: "x86_64"

    version "0.11.0"
    sha256 arm64_linux:  "cbda23a805107c3e8d85731b11b509468994af646faad032d835fce8e2d1b644",
           x86_64_linux: "feea2d79b461fc3a89095d71ea8bd9cdd4caad4d9ea25528fe6b906f0e04ab6a"

    url "https://github.com/FarisZR/selo/releases/download/v0.11.0/selo-cli-linux-#{arch}.tar.gz"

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
