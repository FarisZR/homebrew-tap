cask "selo-cli" do
  arch arm: "arm64", intel: "x86_64"

  version "0.3.0"
  sha256 arm64_linux:  "042aa230d9d208c6eabada43c1e507cdd895f2d4aa0d893061c51affc40f0751",
         x86_64_linux: "bf4f6620b553de17c97160937105c2c2eb3c1ef9d0bbac538247d01210538577"

  url "https://github.com/FarisZR/selo/releases/download/v0.3.0/selo-cli-linux-#{arch}.tar.gz"
  name "Selo CLI"
  desc "Headless CLI and background service for the Selo device network"
  homepage "https://github.com/FarisZR/selo"

  depends_on :linux

  binary "selo"

  artifact "data/io.github.fariszr.Selo.service",
           target: "~/.local/share/dbus-1/services/io.github.fariszr.Selo.service"
  artifact "data/selo.service",
           target: "~/.config/systemd/user/selo.service"

  preflight_steps do
    inreplace "data/selo.service", "/usr/bin/selo", "{{HOMEBREW_PREFIX}}/bin/selo"
    inreplace "data/io.github.fariszr.Selo.service", "/usr/bin/selo", "{{HOMEBREW_PREFIX}}/bin/selo"
  end

  postflight_steps do
    run "bin/selo",
        base:           :homebrew_prefix,
        args:           ["service", "setup", "--quiet"],
        writable_paths: ["~/.config/systemd/user", "~/.config/selo", "/run/user"],
        must_succeed:   false
  end

  uninstall_preflight_steps do
    if_path_exists "bin/selo", base: :homebrew_prefix do
      run "bin/selo",
          base:           :homebrew_prefix,
          args:           ["service", "teardown", "--quiet"],
          writable_paths: ["~/.config/systemd/user", "/run/user"],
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
    For GNOME desktop integration (which also installs selo-cli), run:
      brew install --cask fariszr/tap/selo-gnome
  EOS
end
