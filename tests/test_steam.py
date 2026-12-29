"""Check the depot builder against tiny archives, with no network or credentials."""
from pathlib import Path
import tempfile
import unittest
import zipfile

from tools import package, steam


class SteamPipe(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.output = self.root / "stage"

    def bundle(self, system, entries):
        name = "This-Beach-Sucks-" + package.TARGETS[system][1]
        with zipfile.ZipFile(self.root / (name + ".zip"), "w") as z:
            for entry in entries:
                z.writestr(f"{name}/{entry}", b"content")
            z.writestr(name + "/Play.txt", b"Archive instructions")
            for file in (package.ROOT / "licenses").glob("*.txt"):
                z.writestr(f"{name}/licenses/{file.name}", b"Notice")

    def test_preview_and_launch_files(self):
        self.bundle("Windows", [steam.LAUNCH["Windows"], steam.PC_PACK])
        self.bundle("Linux", [steam.LAUNCH["Linux"], steam.PC_PACK])
        self.bundle("macOS", [steam.MAC_EXE, f"{steam.APP}/Contents/Info.plist",
                              f"{steam.APP}/Contents/Resources/This Beach Sucks.pck"])
        depots = {"Windows": 1001, "Linux": 1002, "macOS": 1003}
        script = steam.stage(1000, depots, self.root, self.output)
        text = script.read_text()
        self.assertIn('"Preview" "1"', text)
        self.assertNotIn("SetLive", text)
        for platform, depot in depots.items():
            self.assertIn(f'"{depot}"', text)
            self.assertIn(f'"{platform}/*"', text)
            directory = self.output / "content" / platform
            self.assertTrue((directory / steam.LAUNCH[platform]).exists())
            self.assertTrue((directory / "licenses/godot-LICENSE.txt").is_file())
            self.assertFalse((directory / "Play.txt").exists())
            self.assertTrue((directory / "How to play.txt").is_file())
        with self.assertRaises(ValueError):
            steam.stage(1000, depots, self.root, self.output)
        self.assertEqual(script.read_text(), text)

    def test_reject_incomplete_or_unexpected_archives(self):
        exe = steam.LAUNCH["Windows"]
        for files in ([exe], [exe, steam.PC_PACK, "steam_appid.txt"],
                      [exe, steam.PC_PACK, "../wrong"], [steam.PC_PACK]):
            with self.subTest(files=files):
                self.bundle("Windows", files)
                with self.assertRaises(ValueError):
                    steam.stage(1000, {"Windows": 1001}, self.root, self.output)
                self.assertFalse(self.output.exists())

    def test_distinct_depots_required(self):
        for platforms in ({}, {"Linux": 1001, "macOS": 1001}):
            with self.assertRaises(ValueError):
                steam.stage(1000, platforms, self.root, self.output)


if __name__ == "__main__":
    unittest.main()
