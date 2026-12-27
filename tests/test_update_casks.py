import importlib.util
from pathlib import Path
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("updater", Path(__file__).resolve().parents[1] / "scripts/update_casks.py")
updater = importlib.util.module_from_spec(spec)
spec.loader.exec_module(updater)


def release(token, tag=None):
    tag = tag or ("build-" + "b" * 40 if "extension" in updater.PROJECTS[token] and token != "knocker-gnome" else "v1.2.3")
    project = updater.PROJECTS[token]
    return {
        "tag_name": tag, "draft": False, "prerelease": token.endswith("@main"),
        "assets": [{"name": name, "state": "uploaded", "digest": "sha256:" + "a" * 64,
                    "browser_download_url": f"https://github.com/{project['repo']}/releases/download/{tag}/{name}"}
                   for name in project["assets"].values()],
    }


class ReleaseValidation(unittest.TestCase):
    def test_jabra_tracks_commits_without_a_preferences_window(self):
        cask = updater.render_cask("jabra-gnome-integration", release("jabra-gnome-integration"))
        self.assertIn('version "' + "b" * 40 + '"', cask)
        self.assertIn('jabra-gnome-integration.tar.gz"', cask)
        self.assertIn('artifact "jabra-integration@fariszr.com"', cask)
        self.assertIn('GNOME Shell 48/49/50/51', cask)
        self.assertIn('jabridge setup', cask)
        self.assertNotIn('gnome-extensions prefs', cask)
        with self.assertRaisesRegex(ValueError, "tag"):
            updater.render_cask("jabra-gnome-integration", release("jabra-gnome-integration", "v1.2.3"))

    def test_extension_version_is_commit_hash(self):
        cask = updater.render_cask("whisper-stt-gnome-extension", release("whisper-stt-gnome-extension"))
        self.assertIn('version "' + "b" * 40 + '"', cask)

    def test_extension_rejects_non_commit_versions(self):
        for tag in ["v1.2.3", "build-main", "build-abcdef0"]:
            with self.subTest(tag=tag), self.assertRaisesRegex(ValueError, "tag"):
                updater.render_cask("whisper-stt-gnome-extension", release("whisper-stt-gnome-extension", tag))

    def test_extension_uses_one_portable_asset_and_user_extension_directory(self):
        cask = updater.render_cask("whisper-stt-gnome-extension", release("whisper-stt-gnome-extension"))
        self.assertIn('whisper-stt-gnome-extension.tar.gz"', cask)
        self.assertIn('sha256 "' + "a" * 64 + '"', cask)
        self.assertIn('artifact "whisper-stt@fariszr.com"', cask)
        self.assertIn('target: "~/.local/share/gnome-shell/extensions/whisper-stt@fariszr.com"', cask)
        self.assertIn('depends_on :linux', cask)
        self.assertNotIn('arch ', cask)
        self.assertNotIn('binary ', cask)

    def test_extension_missing_bundle_is_rejected(self):
        data = release("whisper-stt-gnome-extension")
        data["assets"] = []
        with self.assertRaisesRegex(ValueError, "missing whisper-stt-gnome-extension.tar.gz"):
            updater.render_cask("whisper-stt-gnome-extension", data)

    def test_extension_untrusted_url_is_rejected(self):
        data = release("whisper-stt-gnome-extension")
        data["assets"][0]["browser_download_url"] = "https://example.com/extension.tar.gz"
        with self.assertRaisesRegex(ValueError, "Unexpected"):
            updater.render_cask("whisper-stt-gnome-extension", data)

    def test_no_cli_changes_written_when_extension_bundle_is_incomplete(self):
        data = [release(token) for token in updater.PROJECTS]
        data[list(updater.PROJECTS).index("whisper-stt-gnome-extension")]["assets"] = []
        with patch.object(updater, "latest_release", side_effect=data), patch.object(Path, "write_text") as write:
            with self.assertRaisesRegex(ValueError, "missing"):
                updater.main()
            write.assert_not_called()

    def test_knocker_stable_and_main_channels_use_separate_versions_and_conflict(self):
        for token, tag in [("knocker-gnome", "v1.1.0"), ("knocker-gnome@main", "build-" + "b" * 40)]:
            with self.subTest(token=token):
                cask = updater.render_cask(token, release(token, tag))
                self.assertIn(f"/download/{tag}/knocker-gnome.tar.gz", cask)
                self.assertIn('artifact "Knocker@fariszr.com"', cask)
                self.assertIn('target: "~/.local/share/gnome-shell/extensions/Knocker@fariszr.com"', cask)
                self.assertIn("GNOME Shell 48/49/50/51", cask)
                other = "knocker-gnome" if token.endswith("@main") else "knocker-gnome@main"
                self.assertIn(f'conflicts_with cask: "{other}"', cask)
                self.assertNotIn("whisper", cask)

    def test_knocker_stable_rejects_commit_builds_and_prereleases(self):
        with self.assertRaisesRegex(ValueError, "tag"):
            updater.render_cask("knocker-gnome", release("knocker-gnome", "build-" + "b" * 40))
        data = release("knocker-gnome")
        data["prerelease"] = True
        with self.assertRaisesRegex(ValueError, "stable"):
            updater.render_cask("knocker-gnome", data)
        with self.assertRaisesRegex(ValueError, "tag"):
            updater.render_cask("knocker-gnome@main", release("knocker-gnome@main", "v1.1.0"))

    def test_main_channel_resolves_moving_tag_to_immutable_release(self):
        commit = "c" * 40
        expected = release("knocker-gnome@main", "build-" + commit)
        with patch.object(updater, "github_json", side_effect=[{"object": {"type": "commit", "sha": commit}}, expected]) as fetch:
            self.assertEqual(updater.latest_release("FarisZR/knocker-gnome", "@main"), expected)
            self.assertEqual(fetch.call_args_list[0].args, ("FarisZR/knocker-gnome/git/ref/tags/%40main",))
            self.assertEqual(fetch.call_args_list[1].args, (f"FarisZR/knocker-gnome/releases/tags/build-{commit}",))

    def test_main_channel_rejects_untrusted_tag_target(self):
        with patch.object(updater, "github_json", return_value={"object": {"type": "commit", "sha": "main"}}):
            with self.assertRaisesRegex(ValueError, "reference a commit"):
                updater.latest_release("FarisZR/knocker-gnome", "@main")

    def test_knocker_extension_missing_asset_or_untrusted_tag_is_rejected(self):
        data = release("knocker-gnome")
        data["assets"] = []
        with self.assertRaisesRegex(ValueError, "missing knocker-gnome.tar.gz"):
            updater.render_cask("knocker-gnome", data)
        for tag in ["main", "build-short", 'v1.0.0#{system("bad")}']:
            with self.subTest(tag=tag), self.assertRaisesRegex(ValueError, "tag"):
                updater.render_cask("knocker-gnome", release("knocker-gnome", tag))

    def test_missing_architecture_is_rejected(self):
        data = release("knocker-cli")
        data["assets"].pop()
        with self.assertRaisesRegex(ValueError, "missing"):
            updater.render_cask("knocker-cli", data)

    def test_draft_and_prerelease_are_rejected(self):
        for flag in ["draft", "prerelease"]:
            data = release("knocker-cli")
            data[flag] = True
            with self.assertRaisesRegex(ValueError, "stable"):
                updater.render_cask("knocker-cli", data)

    def test_untrusted_url_is_rejected(self):
        data = release("knocker-cli")
        data["assets"][0]["browser_download_url"] = "https://example.com/binary"
        with self.assertRaisesRegex(ValueError, "Unexpected"):
            updater.render_cask("knocker-cli", data)

    def test_incomplete_upload_is_rejected(self):
        data = release("knocker-cli")
        data["assets"][0]["state"] = "new"
        with self.assertRaises(ValueError):
            updater.render_cask("knocker-cli", data)

    def test_tag_cannot_inject_ruby(self):
        with self.assertRaisesRegex(ValueError, "tag"):
            updater.render_cask("knocker-cli", release("knocker-cli", 'v1.2.3#{system("bad")}'))

    def test_agentic_tag_is_a_stable_release(self):
        cask = updater.render_cask("komodo-agentic-cli", release("komodo-agentic-cli", "v2.2.0-agentic"))
        self.assertIn('version "2.2.0-agentic"', cask)
        self.assertIn('binary "km-#{arch}", target: "km"', cask)

    def mac_release(self, tag):
        data = release("selo", tag)
        data["assets"] = [{
            "name": "Selo-macOS.dmg", "state": "uploaded", "digest": "sha256:" + "c" * 64,
            "browser_download_url": f"https://github.com/FarisZR/selo/releases/download/{tag}/Selo-macOS.dmg",
        }]
        return data

    def test_selo_keeps_platform_versions_and_install_steps_separate(self):
        older = self.mac_release("v1.9.0")
        mac = self.mac_release("v1.10.0")
        linux = release("selo", "v1.11.0")
        for asset in linux["assets"]:
            if asset["name"] == "selo-cli-linux-x86_64.tar.gz":
                asset["digest"] = "sha256:" + "b" * 64
        incomplete = release("selo", "v1.12.0")
        incomplete["assets"].pop()
        pending = self.mac_release("v1.13.0")
        pending["assets"][0]["state"] = "new"
        items = [older, mac, linux, incomplete, pending, dict(mac, tag_name="macos-updates"),
                 dict(self.mac_release("v1.14.0"), draft=True), dict(self.mac_release("v1.15.0"), prerelease=True)]
        cask = updater.render_selo(items)
        self.assertEqual(cask.count('cask "selo" do'), 1)
        apple, linux_part = cask.split("  on_linux do")
        self.assertIn("on_macos do", apple)
        self.assertIn("depends_on macos: :sonoma", apple)
        self.assertIn('version "1.10.0"', apple)
        self.assertIn('/v1.10.0/Selo-macOS.dmg"', apple)
        self.assertIn("c" * 64, apple)
        self.assertIn('auto_updates true', apple)
        self.assertIn('app "Selo.app"', apple)
        self.assertIn('binary "#{appdir}/Selo.app/Contents/Helpers/selo"', apple)
        self.assertNotIn("linux", apple)
        self.assertNotIn("systemd", apple)
        self.assertIn('version "1.11.0"', linux_part)
        self.assertIn('/v1.11.0/selo-cli-linux-#{arch}.tar.gz', linux_part)
        self.assertRegex(linux_part, r'arm64_linux:\s+"a{64}"')
        self.assertRegex(linux_part, r'x86_64_linux:\s+"b{64}"')
        self.assertIn('binary "selo"', linux_part)
        self.assertNotIn("auto_updates", linux_part)
        self.assertNotIn("Selo.app", linux_part)
        self.assertNotIn("dmg", linux_part)

    def test_selo_keeps_mac_installs_after_a_page_of_linux_only_releases(self):
        linux = [release("selo", f"v2.0.{i}") for i in range(100)]
        with patch.object(updater, "github_json", side_effect=[linux, [self.mac_release("v1.9.0")]]) as fetch:
            cask = updater.render_selo(updater.all_releases("FarisZR/selo"))
        self.assertEqual(fetch.call_args_list[1].args, ("FarisZR/selo/releases?per_page=100&page=2",))
        self.assertIn('/v1.9.0/Selo-macOS.dmg"', cask)
        self.assertIn('/v2.0.99/selo-cli-linux-', cask)

    def test_selo_has_no_mac_fallback_or_external_download(self):
        linux = release("selo")
        cask = updater.render_selo([linux])
        self.assertIn("depends_on :linux", cask)
        self.assertNotIn("on_macos", cask)
        mac = self.mac_release("v1.2.3")
        with self.assertRaises(ValueError):
            updater.render_selo([mac])
        mac["assets"][0]["browser_download_url"] = linux["assets"][0]["browser_download_url"]
        with self.assertRaises(ValueError):
            updater.render_selo([linux, mac])

    def test_selo_retired_linux_token_is_a_rename(self):
        import json
        renames = json.loads((updater.ROOT / "cask_renames.json").read_text())
        self.assertEqual(renames["selo-cli"], "selo")
        self.assertNotIn("selo-cli", updater.PROJECTS)

    def test_selo_cli_supports_pre_flatpak_releases(self):
        cli = updater.render_cask("selo", release("selo", "v0.3.0"))
        self.assertIn('version "0.3.0"', cli)
        self.assertIn('selo-cli-linux-#{arch}.tar.gz"', cli)
        self.assertIn('binary "selo"', cli)
        self.assertIn('target: "~/.config/systemd/user/selo.service"', cli)
        self.assertIn('target: "~/.local/share/dbus-1/services/io.github.fariszr.Selo.service"', cli)
        self.assertIn("preflight_steps do", cli)
        self.assertIn("postflight_steps do", cli)
        self.assertIn("uninstall_preflight_steps do", cli)
        self.assertIn('unless_path_exists ".config/selo/service-disabled", base: :home do', cli)
        self.assertIn("network_access: true", cli)
        self.assertIn("HOMEBREW_XDG_RUNTIME_DIR", cli)
        self.assertIn("HOMEBREW_DBUS_SESSION_BUS_ADDRESS", cli)
        self.assertIn('exec "{{HOMEBREW_PREFIX}}/bin/selo" service setup --quiet', cli)
        self.assertIn('exec "{{HOMEBREW_PREFIX}}/bin/selo" service teardown --quiet', cli)
        self.assertNotIn('binary "selo"\n\n  artifact', cli)
        self.assertNotIn("  preflight do", cli)
        self.assertNotIn("  postflight do", cli)
        self.assertIn('loginctl enable-linger "$USER"', cli)
        self.assertIn("selo service disable", cli)
        self.assertNotIn("gnome-shell", cli)
        self.assertNotIn("selo-app", cli)
        self.assertNotIn("nautilus", cli)

        cli_missing = release("selo", "v0.3.0")
        cli_missing["assets"].pop()
        with self.assertRaisesRegex(ValueError, "missing"):
            updater.render_cask("selo", cli_missing)

        self.assertNotIn("Selo.Control.service", cli)
        self.assertNotIn("selo-gnome", updater.PROJECTS)

    def test_selo_installs_control_service_with_flatpak_releases(self):
        data = release("selo")
        data["assets"].append({"name": "selo-repository-inputs.tar"})
        cli = updater.render_cask("selo", data)
        self.assertIn('target: "~/.local/share/dbus-1/services/io.github.fariszr.Selo.Control.service"', cli)
        self.assertIn('inreplace "data/io.github.fariszr.Selo.Control.service", "/usr/bin/selo", "{{HOMEBREW_PREFIX}}/bin/selo"', cli)
        self.assertNotIn("selo-app", cli)
        self.assertNotIn("selo-gnome", cli)
        self.assertIn("Flatpak", cli)

    def test_no_files_written_when_one_release_is_incomplete(self):
        first = release("komodo-agentic-cli")
        second = release("knocker-cli")
        second["assets"] = []
        with patch.object(updater, "latest_release", side_effect=[first, second]), patch.object(Path, "write_text") as write:
            with self.assertRaises(ValueError):
                updater.main()
            write.assert_not_called()


if __name__ == "__main__":
    unittest.main()
