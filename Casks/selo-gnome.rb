cask "selo-gnome" do
  version "0.2.0"
  sha256 "8f43b42293b6ac7495b231c801ab5a328299d8737cd0022776423507407e100e"

  url "https://github.com/FarisZR/selo/releases/download/v0.2.0/selo-gnome.tar.gz"
  name "Selo GNOME Integration"
  desc "GNOME Quick Settings, desktop app, and Files menu for Selo"
  homepage "https://github.com/FarisZR/selo"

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

  preflight do
    bin_dir = "#{HOMEBREW_PREFIX}/bin"
    desktop = staged_path/"data/io.github.fariszr.Selo.desktop"
    desktop.write(desktop.read.sub(/^Exec=selo-app/, "Exec=#{bin_dir}/selo-app"))
  end

  caveats <<~EOS
    Requires GNOME Shell 48/49/50/51 for the Quick Settings extension.
    Install the CLI and background service separately:
      brew install --cask fariszr/tap/selo-cli
    Log out and back in if needed, then enable the extension:
      gnome-extensions enable selo@fariszr.github.io
    For the Files ("Send to") context menu, install your distribution's
    nautilus-python package and restart Files (nautilus -q).
    After upgrading, log out and back in to load the new build.
  EOS
end
