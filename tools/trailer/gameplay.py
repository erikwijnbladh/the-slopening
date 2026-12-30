"""Shoot the 33-second store video at the game's actual clock and mix its stereo output."""
import argparse
from fractions import Fraction
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory

if __package__:
    from . import capture, edit
else:
    import capture
    import edit

FPS = 30
FRAMES = 993
SIZE = 1920, 1080
SCRIPT = "tools/trailer/gameplay.gd"
SHOTS = (25, 58, 68, 70)
MARKER = f"Gameplay cut {FRAMES} frames, 0 errors"
# Keep the editor window size and render settings out of the user's project.
MOVIE = """[display]
window/size/window_width_override=1920
window/size/window_height_override=1080

[editor]
movie_writer/mjpeg_quality=0.98
"""


def check_source(video, audio):
    if (video["codec_name"] != "mjpeg" or video["color_range"] != "pc"
            or video["color_space"] != "bt470bg" or int(video["nb_frames"]) != FRAMES
            or Fraction(video["avg_frame_rate"]) != FPS
            or (video["width"], video["height"]) != SIZE):
        raise ValueError(f"Expected {FRAMES} frames of full-range 1920 × 1080 Godot MJPEG at 30 fps")
    if (audio["codec_name"] != "pcm_s16le" or audio["channels"] != 2 or audio["sample_rate"] != "48000"
            or int(audio["nb_frames"]) != FRAMES * 48000 // FPS):
        raise ValueError("Expected 33.1 seconds of 48 kHz stereo from Movie Maker")


def encode(avi, out, threads, preview):
    if avi.resolve() == out.resolve():
        raise ValueError("Use a separate output for the master")
    check_source(*edit.probe(avi))
    temp = out.with_suffix(".partial.mp4")
    out.parent.mkdir(exist_ok=True, parents=True)
    size = (1280, 720) if preview else SIZE
    vf = (f"scale={size[0]}:{size[1]}:in_color_matrix=bt601:out_color_matrix=bt709:"
          f"in_range=pc:out_range=tv:flags=lanczos,{edit.DELIVERY},setsar=1")
    af = ("aresample=192000,volume=7.65dB,alimiter=limit=0.796:attack=4:release=90:level=0:latency=1,"
          "aresample=48000,apad,atrim=end_sample=1588800,afade=t=out:st=32.4:d=0.69")
    if preview:
        rate = ["-crf", "20", "-maxrate", "6200k", "-bufsize", "10M", "-preset", "fast"]
    else:
        rate = ["-crf", "14", "-maxrate", "33M", "-bufsize", "53M", "-preset", "slow"]
    print(f"Encoding {out}", flush=True)
    edit.run(edit.BASE + [
        "-filter_threads", "1", "-threads", "1", "-i", avi, "-vf", vf, "-af", af,
        "-c:a", "aac", "-b:a", "320k", "-c:v", "libx264", "-threads", threads,
        "-profile:v", "high", "-level:v", "4.1", *rate, "-r", str(FPS), "-fps_mode", "cfr",
        "-video_track_timescale", "30000", "-colorspace", "bt709", "-color_range", "tv",
        "-color_trc", "bt709", "-color_primaries", "bt709", "-g", "60", "-bf", "2",
        "-force_key_frames", "7.366667,9.766667", "-movflags", "+faststart",
        "-metadata", "title=This Beach Sucks | Gameplay", temp])
    edit.check_stream(temp, FRAMES, size, audio=True)
    edit.verify(temp, threads)
    temp.replace(out)


def stage(dest):
    """Use a private project for Movie Maker's config and import cache."""
    for name in ("project.godot", "main.tscn"):
        shutil.copyfile(capture.ROOT / name, dest / name)
    for name in ("assets", "src"):
        shutil.copytree(capture.ROOT / name, dest / name)
    (dest / SCRIPT).parent.mkdir(parents=True)
    for name in (SCRIPT, "tools/.gdignore", "tools/trailer/beach.gd"):
        shutil.copyfile(capture.ROOT / name, dest / name)
    (dest / "override.cfg").write_text(MOVIE, encoding="utf-8")


def record(args, work, dest):
    engine = args.godot
    if not args.fixtures or args.audit:
        capture.godot(engine, ["--headless", "--import"])
    fixtures = (args.fixtures or capture.make_fixtures(engine)).resolve()
    for i in SHOTS:
        path = fixtures / f"trip-{i:03d}.sav"
        if not path.is_file():
            sys.exit(f"Missing fixture {path}. Run without --fixtures to record a campaign.")
    print(f"Campaign directory for --fixtures: {fixtures}", flush=True)
    params = ["--fixed-fps", str(FPS), "--quit-after", "1400", "-s", SCRIPT, "--"]
    if args.audit:
        capture.godot(engine, ["--headless", *params, "audit", str(fixtures)], MARKER)
        return
    with TemporaryDirectory(dir=work) as tmp:
        project = Path(tmp)
        stage(project)
        path = ["--path", str(project)]
        capture.godot(engine, [*path, "--headless", "--import"])
        avi = project / "gameplay.avi"
        capture.godot(engine, [*path, "--windowed", "--resolution", "1920x1080",
                               "--disable-vsync", "--write-movie", str(avi),
                               *params, "record", str(fixtures)], MARKER)
        check_source(*edit.probe(avi))
        avi.replace(dest)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path, help="directory for the recording and finished movie")
    parser.add_argument("--godot", default=shutil.which("godot") or "godot4")
    parser.add_argument("--fixtures", type=Path, help="campaign directory from capture.py")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--audit", action="store_true", help="check the cut headlessly, without video")
    mode.add_argument("--encode", type=Path, help="encode an existing gameplay.avi without using Godot")
    parser.add_argument("--threads", type=int, default=3)
    parser.add_argument("--preview", action="store_true", help="produce a 720p sharing copy")
    parser.add_argument("--out", type=Path, help="choose the destination .mp4")
    args = parser.parse_args()
    if args.threads < 1 or (args.out and args.out.suffix.lower() != ".mp4"):
        parser.error("Provide at least one thread and an MP4 destination.")
    work = args.work.resolve()
    work.mkdir(parents=True, exist_ok=True)
    if (capture.ROOT / "src") in (work, *work.parents) or (capture.ROOT / "assets") in (work, *work.parents):
        parser.error("Choose a work directory outside src and assets.")
    avi = args.encode.resolve() if args.encode else work / "gameplay.avi"
    if not args.encode:
        record(args, work, avi)
    if not args.audit:
        name = "This-Beach-Sucks-Gameplay" + ("-Preview" if args.preview else "") + ".mp4"
        encode(avi, args.out.resolve() if args.out else work / name, str(args.threads), args.preview)


if __name__ == "__main__":
    main()
