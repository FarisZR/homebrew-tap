cask "wisp" do
  arch arm: "arm64", intel: "x86_64"

  version "3.0.0"
  sha256 arm64_linux:  "af409090e31fe36fd92521998644db178c04df177ee5e6080171c2d25c16ade1",
         x86_64_linux: "6cec1f9729e377047d7c8fbc23d66c7ced40668edebbcf7ce1fbfa530ae3cb8d"

  url "https://github.com/FarisZR/wisp/releases/download/v3.0.0/wisp-linux-#{arch}.tar.gz"
  name "Wisp"
  desc "Send files directly between your paired devices"
  homepage "https://github.com/FarisZR/wisp"

  depends_on :linux

  binary "wisp"
  binary "app/wisp-app", target: "wisp-app"

  artifact "gnome-extension",
           target: "~/.local/share/gnome-shell/extensions/wisp@fariszr.github.io"
  artifact "nautilus/wisp-nautilus.py",
           target: "~/.local/share/nautilus-python/extensions/wisp-nautilus.py"
  artifact "data/io.github.fariszr.Wisp.desktop",
           target: "~/.local/share/applications/io.github.fariszr.Wisp.desktop"
  artifact "data/io.github.fariszr.Wisp.metainfo.xml",
           target: "~/.local/share/metainfo/io.github.fariszr.Wisp.metainfo.xml"
  artifact "data/icons/hicolor/scalable/apps/io.github.fariszr.Wisp.svg",
           target: "~/.local/share/icons/hicolor/scalable/apps/io.github.fariszr.Wisp.svg"
  artifact "data/icons/hicolor/symbolic/apps/io.github.fariszr.Wisp-symbolic.svg",
           target: "~/.local/share/icons/hicolor/symbolic/apps/io.github.fariszr.Wisp-symbolic.svg"
  artifact "data/io.github.fariszr.Wisp.service",
           target: "~/.local/share/dbus-1/services/io.github.fariszr.Wisp.service"
  artifact "data/wisp.service",
           target: "~/.config/systemd/user/wisp.service"

  preflight do
    bin_dir = "#{HOMEBREW_PREFIX}/bin"
    %w[data/wisp.service data/io.github.fariszr.Wisp.service].each do |rel|
      path = staged_path/rel
      path.write(path.read.gsub("/usr/bin/wisp", "#{bin_dir}/wisp"))
    end
    desktop = staged_path/"data/io.github.fariszr.Wisp.desktop"
    desktop.write(desktop.read.sub(/^Exec=wisp-app/, "Exec=#{bin_dir}/wisp-app"))
  end

  postflight do
    system "systemctl", "--user", "daemon-reload", out: File::NULL, err: File::NULL
    if system("systemctl", "--user", "is-active", "--quiet", "wisp.service", out: File::NULL, err: File::NULL)
      system "systemctl", "--user", "restart", "wisp.service", out: File::NULL, err: File::NULL
    end
  rescue Errno::ENOENT
    nil
  end

  caveats <<~EOS
    Requires GNOME Shell 48/49/50/51 for the Quick Settings extension.
    Enable the background service and extension once:
      systemctl --user daemon-reload
      systemctl --user enable --now wisp.service
      gnome-extensions enable wisp@fariszr.github.io
    For the Files ("Send to") context menu, install your distribution's
    nautilus-python package and restart Files (nautilus -q).
    After upgrading, log out and back in if the GNOME Shell extension changed.
  EOS
end
