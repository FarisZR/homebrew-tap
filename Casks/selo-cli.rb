cask "selo-cli" do
  arch arm: "arm64", intel: "x86_64"

  version "0.2.0"
  sha256 arm64_linux:  "cf86502fd48d25256a7ae777ab78dfdc5a1620e8d73a57da038f5eeb58bfef8a",
         x86_64_linux: "98914ed13be02f48ac199c4c2eeccea5c5899029a84679f0293d4e926fe3ab9e"

  url "https://github.com/FarisZR/selo/releases/download/v0.2.0/selo-cli-linux-#{arch}.tar.gz"
  name "Selo CLI"
  desc "Headless CLI and background service for the Selo device network"
  homepage "https://github.com/FarisZR/selo"

  depends_on :linux

  binary "selo"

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
    Enable the background service once:
      systemctl --user daemon-reload
      systemctl --user enable --now selo.service
    On a headless server, keep it running after logout with:
      loginctl enable-linger "$USER"
    Join your device network with:
      selo pair
    For GNOME desktop integration, install separately:
      brew install --cask fariszr/tap/selo-gnome
  EOS
end
