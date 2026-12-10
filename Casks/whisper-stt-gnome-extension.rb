cask "whisper-stt-gnome-extension" do
  version "75bda8106662198c8b78291b72d0e6dd8e1ab7f0"
  sha256 "63e7cfd224602a2ad7c8a11f8ddab14beff15a30b50f1afd561e5a7866bcd06d"

  url "https://github.com/FarisZR/whisper-stt-gnome-extension/releases/download/build-75bda8106662198c8b78291b72d0e6dd8e1ab7f0/whisper-stt-gnome-extension.tar.gz"
  name "Whisper STT GNOME Extension"
  desc "GNOME dictation using an OpenAI-compatible speech-to-text endpoint"
  homepage "https://github.com/FarisZR/whisper-stt-gnome-extension"

  depends_on :linux

  artifact "whisper-stt@fariszr.com",
           target: "~/.local/share/gnome-shell/extensions/whisper-stt@fariszr.com"

  caveats <<~EOS
    Requires GNOME Shell 49/50/51, GStreamer tools/plugins (including pulseaudio),
    curl, and libcanberra's canberra-gtk-play for notification sounds.
    Log out and back in, then enable the extension:
      gnome-extensions enable whisper-stt@fariszr.com
    Configure your transcription endpoint in:
      gnome-extensions prefs whisper-stt@fariszr.com
    After upgrading, log out and back in to load the new build.
  EOS
end
