cask "selo" do
  arch arm: "arm64", intel: "x86_64"

  version "0.1.0"
  sha256 arm64_linux:  "e159a14589f39dfac930fb86aea565b7424b8698e617bca0e0653ed0c762c7bc",
         x86_64_linux: "91887b5ffde5b89f0bc6f4aa2cdfd1ab128d6603fe2bb1c8b50962745d68a0e0"

  url "https://github.com/FarisZR/selo/releases/download/v0.1.0/selo-linux-#{arch}.tar.gz"
  name "Selo"
  desc "Send files, share your clipboard, and mirror notifications across your devices"
  homepage "https://github.com/FarisZR/selo"

  depends_on :linux

  binary "selo"
  binary "app/selo-app", target: "selo-app"

  artifact "gnome-extension",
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
  artifact "data/io.github.fariszr.Selo.service",
           target: "~/.local/share/dbus-1/services/io.github.fariszr.Selo.service"
  artifact "data/selo.service",
           target: "~/.config/systemd/user/selo.service"

  preflight do
    bin_dir = "#{HOMEBREW_PREFIX}/bin"
    %w[data/selo.service data/io.github.fariszr.Selo.service].each do |rel|
      path = staged_path/rel
      path.write(path.read.gsub("/usr/bin/selo", "#{bin_dir}/selo"))
    end
    desktop = staged_path/"data/io.github.fariszr.Selo.desktop"
    desktop.write(desktop.read.sub(/^Exec=selo-app/, "Exec=#{bin_dir}/selo-app"))
  end

  postflight do
    system "systemctl", "--user", "daemon-reload", out: File::NULL, err: File::NULL
    if system("systemctl", "--user", "is-active", "--quiet", "selo.service", out: File::NULL, err: File::NULL)
      system "systemctl", "--user", "restart", "selo.service", out: File::NULL, err: File::NULL
    end
  rescue Errno::ENOENT
    nil
  end

  caveats <<~EOS
    Requires GNOME Shell 48/49/50/51 for the Quick Settings extension.
    Enable the background service and extension once:
      systemctl --user daemon-reload
      systemctl --user enable --now selo.service
      gnome-extensions enable selo@fariszr.github.io
    For the Files ("Send to") context menu, install your distribution's
    nautilus-python package and restart Files (nautilus -q).
    After upgrading, log out and back in if the GNOME Shell extension changed.
  EOS
end
