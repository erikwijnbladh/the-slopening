"""Check the edit against the capture plan without rendering the game."""
from pathlib import Path
import tempfile
import unittest

from tools.trailer import capture, edit, timeline


class Edit(unittest.TestCase):
    def test_timeline(self):
        plan = list(timeline.cuts())
        self.assertEqual(len(plan), 25)
        self.assertEqual(plan[0][0].start, 0)
        self.assertEqual(plan[-1][1], 49 * 30)
        for shot, stop in plan:
            with self.subTest(take=shot.slug, offset=shot.first):
                self.assertGreater(stop, shot.start)
                count = stop - shot.start
                source = list(edit.inputs(Path("."), shot, count))
                self.assertEqual(len(source), len(set(source)))
                if shot.slug == "lagoon":
                    self.assertEqual(count, 150)
                    self.assertEqual(len(source), 300)
                    self.assertIn("fade=t=out", edit.filters(shot))
                elif shot.slug == "horizon":
                    self.assertEqual(count, 150)
                    self.assertEqual(len(source), capture.TAKES["horizon"][2])
                    self.assertEqual(len(source), 132)
                    self.assertEqual(source[-1].name, "horizon-0131.png")
                    self.assertIn("tpad=start_mode=add:", edit.filters(shot))
                    self.assertIn("stop_mode=add", edit.filters(shot))
                else:
                    self.assertEqual(len(source), count)
                    self.assertNotIn("tpad", edit.filters(shot))

    def test_captions(self):
        previous = 0
        for start, end, _ in timeline.CAPTIONS:
            self.assertLessEqual(previous, start)
            self.assertLess(start, end)
            previous = end
        self.assertLess(previous, timeline.SHOTS[-1].start)
        with tempfile.TemporaryDirectory() as work:
            dest = Path(work) / "trailer.mp4"
            edit.write_captions(dest)
            sub = dest.with_suffix(".en.srt").read_text(encoding="utf-8")
            self.assertIn("00:00:41,033 --> 00:00:43,533", sub)
            self.assertIn("We meant your towels.", sub)
            self.assertTrue(dest.with_suffix(".en.vtt").read_text().startswith("WEBVTT"))
