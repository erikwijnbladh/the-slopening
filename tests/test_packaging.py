"""Offline distribution checks. Use python3 -m unittest discover -s tests."""
from contextlib import redirect_stdout
import io
from pathlib import Path
import tempfile
import unittest
import zipfile

from tools import package


class Playtest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)

    def test_only_game_files_are_included(self):
        for target in ("Windows", "Linux"):
            with self.subTest(target=target):
                path, label = package.TARGETS[target]
                exe = self.root / path
                exe.parent.mkdir(parents=True)
                exe.write_bytes(b"game")
                exe.with_suffix(".pck").write_bytes(b"pack")
                (exe.parent / "old.exe").write_bytes(b"obsolete")
                (exe.parent / "unused.dll").write_bytes(b"unused")
                with redirect_stdout(io.StringIO()):
                    package.archive(target, exe, self.root)
                name = "This-Beach-Sucks-" + label
                with zipfile.ZipFile(self.root / (name + ".zip")) as z:
                    files = {f.removeprefix(name + "/") for f in z.namelist()}
                    self.assertEqual({f for f in files if "/" not in f},
                                     {exe.name, "ThisBeachSucks.pck", "Play.txt"})
                    notices = {
                        "licenses/Anton-OFL.txt", "licenses/BarlowSemiCondensed-OFL.txt",
                        "licenses/godot-COPYRIGHT.txt", "licenses/godot-LICENSE.txt",
                        "licenses/Natural-Earth.txt",
                    }
                    self.assertSetEqual({f for f in files if f.startswith("licenses/")}, notices)
                    for path in notices:
                        self.assertEqual(z.read(name + "/" + path), (package.ROOT / path).read_bytes())
                    notes = z.read(name + "/Play.txt").decode()
                    self.assertIn(exe.name, notes)
                    self.assertIn("Playtest " + package.version(), notes)

    def test_standalone_player_guide(self):
        guide = package.guide()
        for wanted in ("Sculpture park".upper(), "Left mouse", "Rebind keys", "Track price", "96%",
                       "Launch into orbit", "94%", "Spin", "Find more"):
            self.assertIn(wanted, guide)
        for markup in ("##", "**", "|", "## Development"):
            self.assertNotIn(markup, guide)
        self.assertLessEqual(max(map(len, guide.splitlines())), 82)


if __name__ == "__main__":
    unittest.main()
