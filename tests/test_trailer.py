"""Check the edit against the capture plan without rendering the game."""
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from tools.trailer import capture, check_motion, edit, gameplay, shutter, timeline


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

    def test_portrait(self):
        for length in (15, 20):
            plan = list(timeline.cuts(length))
            self.assertEqual(len(plan), 10 if length == 15 else 11)
            current = 0
            for shot, stop in plan:
                self.assertEqual(shot.start, current)
                self.assertGreater(stop, current)
                graph = edit.filters(shot, length)
                self.assertNotIn("crop=", graph)
                self.assertNotIn("drawbox=", graph)
                files = list(edit.inputs(Path("."), shot, stop - current))
                self.assertEqual(len(files), len(set(files)))
                if shot.slug == "horizon":
                    self.assertEqual(stop - current, 150)
                    self.assertEqual(len(files), capture.PORTRAIT["flight"][2])
                    self.assertIn("trim=end_frame=132", graph)
                    self.assertIn("tpad=start_mode=add:", graph)
                elif shot.slug == "buoy":
                    self.assertEqual(stop - current, 71)
                    self.assertEqual(len(files), 2 * capture.PORTRAIT["lettering"][2])
                    self.assertEqual(files[-1], Path("lettering/title-0070.png"))
                    self.assertIn("overlay=", graph)
                else:
                    self.assertEqual(len(files), stop - current)
                    self.assertNotIn("tpad", graph)
                current = stop
            self.assertEqual(current, length * 30)
        with self.assertRaises(ValueError):
            list(timeline.cuts(29))

    def test_png_guard(self):
        with tempfile.TemporaryDirectory() as work:
            dest = Path(work) / "frame.png"
            self.assertFalse(edit.ok_png(dest))
            # Only the signature, size and end chunk are checked before
            # FFmpeg decodes a take. An incomplete render should wait.
            header = bytes.fromhex("89504e470d0a1a0a 0000000d 49484452 00000780 00000438")
            dest.write_bytes(header)
            self.assertFalse(edit.ok_png(dest))
            dest.write_bytes(header + edit.END_PNG)
            self.assertTrue(edit.ok_png(dest))
            self.assertFalse(edit.ok_png(dest, (1080, 1920)))

    def test_packet_order_and_timing(self):
        info = {
            "streams": [{"nb_frames": "3", "avg_frame_rate": "30/1", "time_base": "1/30000"}],
            "packets": [{"pts": t, "duration": 1000} for t in (0, 2000, 1000)],
        }
        self.assertEqual(check_motion.check_times(info), 3)
        info["packets"][1]["duration"] = 0
        with self.assertRaisesRegex(ValueError, "Uneven presentation"):
            check_motion.check_times(info)
        info["packets"].pop()
        with self.assertRaisesRegex(ValueError, "video packets"):
            check_motion.check_times(info)

    def test_held_frames(self):
        for run in (5, 15, 20, 49):
            n = run * timeline.FPS
            changes = [45] * (n - 1)
            if run != 15:
                start = n - 150
                if run == 49:
                    changes[start - 1] = 0
                changes[start:start + 10] = [0] * 10
                changes[-7:] = [0] * 7
            self.assertGreater(check_motion.check_changes(changes, n), n - 20)
            changes[-19] = 0
            with self.assertRaisesRegex(ValueError, "frame pairs"):
                check_motion.check_changes(changes, n)
            with self.assertRaisesRegex(ValueError, "Decoded"):
                check_motion.check_changes(changes[:-1], n)

    def test_delivery_colour_tags(self):
        capture = dict(codec_name="h264", nb_frames="300", width=1920, height=1080,
                       avg_frame_rate="60/1", start_time="0", duration="5",
                       pix_fmt="gbrp", color_range="pc")
        clip = capture | dict(pix_fmt="yuv420p", color_range="tv", color_space="bt709",
                              color_primaries="bt709", color_transfer="bt709")
        audio = dict(codec_name="aac", channels=2, sample_rate="48000", start_time="0", duration="5")
        with patch.object(edit, "probe", return_value=[capture]):
            edit.check_stream("rgb.mp4", 300, (1920, 1080), fps=60)
        with patch.object(edit, "probe", return_value=[clip, audio]):
            edit.check_stream("teaser.mp4", 300, (1920, 1080), audio=True, fps=60)
        for tag in ("pix_fmt", "color_range", "color_space", "color_primaries", "color_transfer"):
            bad = clip.copy()
            del bad[tag]
            with self.subTest(tag=tag), patch.object(edit, "probe", return_value=[bad, audio]):
                with self.assertRaisesRegex(ValueError, "BT.709"):
                    edit.check_stream("teaser.mp4", 300, (1920, 1080), audio=True, fps=60)

    def test_gameplay_capture(self):
        video = dict(codec_name="mjpeg", color_range="pc", color_space="bt470bg", nb_frames="993",
                     avg_frame_rate="30/1", width=1920, height=1080)
        audio = dict(codec_name="pcm_s16le", channels=2, sample_rate="48000", nb_frames="1588800")
        gameplay.check_source(video, audio)
        for override in (dict(nb_frames="992"), dict(color_range="tv"), dict(width=1280)):
            with self.assertRaisesRegex(ValueError, "993 frames"):
                gameplay.check_source(video | override, audio)
        with self.assertRaisesRegex(ValueError, "stereo"):
            gameplay.check_source(video, audio | {"channels": 1})
        with self.assertRaisesRegex(ValueError, "stereo"):
            gameplay.check_source(video, audio | {"nb_frames": "1588799"})

    def test_ascent_shutter(self):
        self.assertEqual(shutter.COUNT, capture.TAKES["horizon"][2])
        self.assertEqual(shutter.COUNT, capture.PORTRAIT["flight"][2])
        self.assertIn("tmix=frames=6", shutter.exposure(30))
        self.assertIn("tmix=frames=4", shutter.exposure(60))
        with self.assertRaises(ValueError):
            shutter.exposure(23)
        n = 5 * 60
        info = {
            "streams": [{"nb_frames": str(n), "avg_frame_rate": "60/1", "time_base": "1/60000"}],
            "packets": [{"pts": i * 1000, "duration": 1000} for i in range(n)],
        }
        self.assertEqual(check_motion.check_times(info, 60), n)
        changes = [0] * 20 + [20] * 264 + [0] * 15
        self.assertEqual(check_motion.check_changes(changes, n, 60), 264)
        for endpoint in (20, 283):
            frozen = list(changes)
            frozen[endpoint] = 0
            with self.assertRaisesRegex(ValueError, "frame pairs"):
                check_motion.check_changes(frozen, n, 60)
        with tempfile.TemporaryDirectory() as work:
            folder = Path(work)
            with self.assertRaisesRegex(ValueError, "missing 1320"):
                shutter.sources(folder, (1920, 1080))
            with self.assertRaisesRegex(ValueError, "separate folders"):
                shutter.develop(folder, folder, None, "1")

    def test_sound_captions(self):
        for phone in (15, 20, None):
            with self.subTest(phone=phone), tempfile.TemporaryDirectory() as work:
                length = (phone * timeline.FPS if phone else timeline.FRAMES)
                cues = list(timeline.sdh(phone))
                previous = 0
                for a, b, text in cues:
                    self.assertLessEqual(previous, a)
                    self.assertGreaterEqual(b - a, 24)
                    self.assertLessEqual(b, length)
                    self.assertLessEqual(len(text) * timeline.FPS, 20 * (b - a))
                    self.assertLessEqual(max(map(len, text.splitlines())), 42)
                    previous = b
                if phone is None:
                    for _, _, spoken in timeline.CAPTIONS:
                        self.assertTrue(any(spoken in t for _, _, t in cues))
                if phone != 15:
                    self.assertEqual(previous, length - timeline.BLACK_OUT)
                    self.assertIn("Motor", cues[-1][2])
                else:
                    self.assertEqual(previous, length)
                    self.assertIn("Squeak", cues[-1][2])
                out = Path(work) / "take.mp4"
                edit.write_captions(out, phone)
                self.assertEqual(out.with_suffix(".en.srt").exists(), not phone)
                for suffix in (".en.sdh.vtt", ".en.sdh.srt"):
                    data = out.with_suffix(suffix).read_text(encoding="utf-8")
                    self.assertEqual(data.count(" --> "), len(cues))
                    self.assertIn(cues[-1][2], data)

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
