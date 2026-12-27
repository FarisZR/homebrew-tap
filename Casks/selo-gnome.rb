cask "selo-gnome" do
  version "0.6.0"
  sha256 "d15c6ca38d240e382d6c25dd071f8002c2a25f2bbef74098fc8bb6165d840ee0"

  url "https://github.com/FarisZR/selo/releases/download/v0.6.0/selo-gnome.tar.gz"
  name "Selo GNOME Integration"
  desc "GNOME Quick Settings, desktop app, and Files menu for Selo"
  homepage "https://github.com/FarisZR/selo"

  depends_on cask: "fariszr/tap/selo-cli"
  depends_on :linux

  binary "app/selo-app", target: "selo-app"
  artifact "selo@fariszr.github.io",
           target: "~/.local/share/gnome-shell/extensions/selo@fariszr.github.io"
  artifact "nautilus/selo-nautilus.py",
           target: "~/.local/share/nautilus-python/extensions/selo-nautilus.py"
  artifact "data/io.github.fariszr.Selo.desktop",
           target: "~/.local/share/applications/io.github.fariszr.Selo.desktop"
  artifact "data/io.github.fariszr.Selo.metainfo.xml",
           target: "~/.local/share/metainfo/io.github.fariszr.Selo.metainfo.xml"
  artifact "data/icons/hicolor/scalable/apps/io.github.fariszr.Selo.svg",
           target: "~/.local/share/icons/hicolor/scalable/apps/io.github.fariszr.Selo.svg"
  artifact "data/icons/hicolor/symbolic/apps/io.github.fariszr.Selo-symbolic.svg",
           target: "~/.local/share/icons/hicolor/symbolic/apps/io.github.fariszr.Selo-symbolic.svg"

  preflight_steps do
    inreplace "data/io.github.fariszr.Selo.desktop", /^Exec=selo-app/, "Exec={{HOMEBREW_PREFIX}}/bin/selo-app"
  end

  postflight_steps do
    run "/bin/sh",
        args:           [
          "-c",
          'export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-${HOMEBREW_XDG_RUNTIME_DIR:-/run/user/$(id -u)}}"; ' \
          '[ -n "${DBUS_SESSION_BUS_ADDRESS:-$HOMEBREW_DBUS_SESSION_BUS_ADDRESS}" ] && ' \
          'export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-$HOMEBREW_DBUS_SESSION_BUS_ADDRESS}"; ' \
          'exec gnome-extensions enable selo@fariszr.github.io',
        ],
        writable_paths: ["/run/user"],
        network_access: true,
        must_succeed:   false,
        print_stderr:   false
  end

  caveats <<~EOS
    Requires GNOME Shell 48/49/50/51 for the Quick Settings extension.
    selo-cli and the selo.service background service are installed and
    started automatically. Turn the service off anytime from Preferences
    or with `selo service disable`.
    Log out and back in if needed to load the extension:
      gnome-extensions enable selo@fariszr.github.io
    For the Files ("Send to") context menu, install your distribution's
    nautilus-python package and restart Files (nautilus -q).
    After upgrading, log out and back in to load the new build.
  EOS
end
