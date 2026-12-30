"""Expose the ascent from actual 300 Hz camera samples for 30 or 60 fps delivery."""
import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

if __package__:
    from . import edit
    from .timeline import BLACK_IN, BLACK_OUT, FPS, HEIGHT, WIDTH, SHOTS, picture_count, FRAMES
else:
    import edit
    from timeline import BLACK_IN, BLACK_OUT, FPS, HEIGHT, WIDTH, SHOTS, picture_count, FRAMES

RATE = FPS * 10
COUNT = picture_count(SHOTS[-1], FRAMES)


def exposure(fps):
    """Use a symmetric shutter about each frame. Integrate in linear light.

    At 30 Hz expose samples 0..5 of every ten. At 60 Hz expose 1..4 and
    6..9. Both centre their first frame at sample 2.5. Half-weight the
    endpoints. Never blend adjacent frames of the delivered 30 Hz movie.
    """
    if fps not in (FPS, FPS * 2):
        raise ValueError(f"Unknown delivery rate {fps}")
    stride = RATE // fps
    weights = "0.5 1 1 1 1 0.5" if fps == FPS else "0.5 1 1 0.5"
    stop = 5 if fps == FPS else 4

    def gamma(power):
        return "lutrgb=" + ":".join(
            f"{c}='pow(val/maxval,{power})*maxval'" for c in "rgb")

    return (f"format=gbrp16le,{gamma('2.2')},tmix=frames={len(weights.split())}:weights='{weights}',"
            f"select='eq(mod(n,{stride}),{stop})',{gamma('1/2.2')},"
            f"format=rgb24,setsar=1,settb=expr=1/{fps},setpts=N")


def sources(folder, size):
    missing = [i for i in range(COUNT * 10)
               if not edit.ok_png(folder / f"horizon-{i:04d}.png", size)]
    if missing:
        raise ValueError(f"{folder}: missing {len(missing)} exposures, first is {missing[0]:04d}")


def negatives(folder, threads):
    return edit.BASE + ["-filter_threads", threads, "-threads", threads, "-framerate", str(RATE),
                        "-start_number", "0", "-i", folder / "horizon-%04d.png"]


def develop(folder, dest, size, threads):
    if folder == dest:
        raise ValueError("Keep the camera samples and the finished sequence in separate folders.")
    sources(folder, size)
    dest.mkdir(exist_ok=True, parents=True)
    with TemporaryDirectory(dir=dest) as tmp:
        edit.run(negatives(folder, threads) + [
            "-vf", exposure(FPS), "-an", "-r", str(FPS), "-fps_mode", "cfr", "-threads", threads,
            "-frames:v", str(COUNT), "-start_number", "0", "-compression_level", "3",
            Path(tmp) / "horizon-%04d.png"])
        frames = [Path(tmp) / f"horizon-{i:04d}.png" for i in range(COUNT)]
        if any(not edit.ok_png(f, size) for f in frames):
            raise ValueError("Incomplete shutter pass")
        for frame in frames:
            frame.replace(dest / frame.name)
    print(f"Developed {COUNT} frames in {dest}", flush=True)


def tease(folder, out, size, threads):
    """The five-second 60 fps version uses the last five seconds of the short mix."""
    sources(folder, size)
    fps = FPS * 2
    phone = size[0] < size[1]
    out.parent.mkdir(exist_ok=True, parents=True)
    temp = out.with_suffix(".partial.mp4")
    chain = [exposure(fps), edit.treatment(SHOTS[-1]), "format=rgb24"]
    if not phone:
        chain.append(edit.MATTE)
    chain.extend([f"trim=end_frame={COUNT*2}", "fade=t=in:start_frame=0:nb_frames=12",
                  f"tpad=start_mode=add:start={BLACK_IN*2}:stop_mode=add:stop={BLACK_OUT*2}",
                  # tpad sees the source's nominal 300 fps even after select.
                  # Number every frame once after adding the black leader.
                  f"settb=expr=1/{fps}", "setpts=N",
                  "scale=iw:ih:out_range=tv:out_color_matrix=bt709", "format=yuv420p"])
    edit.run(negatives(folder, threads) + [
        "-i", edit.SHORT_MIX, "-map", "0:v:0", "-map", "1:a:0", "-vf", ",".join(chain),
        "-af", "atrim=start_sample=720000:end_sample=960000,asetpts=N/SR/TB",
        "-c:a", "aac", "-b:a", "320k", "-c:v", "libx264", "-preset", "slow",
        "-crf", "14", "-maxrate", "40M", "-bufsize", "60M", "-threads", threads,
        "-r", str(fps), "-fps_mode", "cfr", "-video_track_timescale", "60000",
        "-color_range", "tv", "-colorspace", "bt709", "-color_trc", "bt709",
        "-color_primaries", "bt709", "-g", str(fps * 2), "-movflags", "+faststart",
        "-metadata", "title=This Beach Sucks | One more job", temp])
    edit.check_stream(temp, fps * 5, size, audio=True, fps=fps)
    edit.verify(temp, threads)
    temp.replace(out)
    print(f"Exported {out}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("samples", type=Path, help="directory with the 300 fps Godot capture")
    parser.add_argument("--phone", action="store_true", help="use a portrait capture")
    parser.add_argument("--threads", type=int, default=3)
    parser.add_argument("--frames", type=Path, help="folder for the 132 finished 30 Hz frames")
    parser.add_argument("--tease", type=Path, help="export a standalone 60 fps MP4 with sound")
    args = parser.parse_args()
    if args.threads < 1 or not (args.frames or args.tease):
        parser.error("Pass --frames or --tease and use at least one thread.")
    if args.tease and args.tease.suffix.lower() != ".mp4":
        parser.error("--tease must be an MP4 file")
    folder = args.samples.resolve()
    size = (HEIGHT, WIDTH) if args.phone else (WIDTH, HEIGHT)
    if args.frames:
        develop(folder, args.frames.resolve(), size, str(args.threads))
    if args.tease:
        tease(folder, args.tease.resolve(), size, str(args.threads))


if __name__ == "__main__":
    main()
