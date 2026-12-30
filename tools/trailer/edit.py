"""Conform the trailer from lossless Godot and Cycles frames, then master to MP4."""
import argparse
import json
from pathlib import Path
import struct
import subprocess
import sys
from tempfile import TemporaryDirectory

if __package__:
    from .check_motion import verify
    from .timeline import BLACK_IN, BLACK_OUT, CAPTIONS, FPS, FRAMES, HEIGHT, SCOPE, WIDTH, cuts, picture_count, sdh
else:
    from check_motion import verify
    from timeline import BLACK_IN, BLACK_OUT, CAPTIONS, FPS, FRAMES, HEIGHT, SCOPE, WIDTH, cuts, picture_count, sdh

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
MIX = HERE / "mix.m4a"
SHORT_MIX = HERE / "short.flac"
TITLE = "This Beach Sucks | Leave Nothing Behind"
FONT = "assets/fonts/BarlowSemiCondensed-Bold.ttf"
END_PNG = b"\x00\x00\x00\x00IEND\xaeB\x60\x82"
BASE = ["ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-xerror", "-y"]
# FFmpeg 7 can retain the capture's unspecified transfer and primaries even
# with -color_trc and -color_primaries. Tag the frames after the final scale
# so the H.264 VUI and the MP4 container describe the same BT.709 output.
DELIVERY = ("format=yuv420p,setparams=range=tv:color_primaries=bt709:"
            "color_trc=bt709:colorspace=bt709")
# Keep the highlights golden and the water cold. Leave the enamel card colours alone.
BEACH = (
    "curves=interp=pchip:"
    "r='0/.012 .20/.179 .57/.607 .82/.871 1/1':"
    "g='0/.018 .20/.195 .60/.634 .84/.864 1/1':"
    "b='0/.039 .22/.241 .50/.519 .80/.798 1/.985',"
    "vibrance=intensity=.135,vignette=angle=PI/8.7"
)
SHOP = "vignette=angle=PI/11.2"
TABLETOP = "vignette=angle=PI/10"
MATTE = (f"drawbox=x=0:y=0:w=iw:h={SCOPE}:color=black:t=fill,"
         f"drawbox=x=0:y=ih-{SCOPE}:w=iw:h={SCOPE}:color=black:t=fill")


def run(args):
    subprocess.run(args, cwd=PROJECT, check=True)


def probe(path):
    info = subprocess.check_output(
        ["ffprobe", "-loglevel", "error", "-show_streams", "-of", "json", path])
    return json.loads(info)["streams"]


def check_stream(path, frames, size, audio=False, fps=FPS):
    """Catch missing frames, offsets introduced by concatenation and bad AAC timing."""
    streams = probe(path)
    video = streams[0]
    target = frames / fps
    if (video["codec_name"] != "h264" or int(video["nb_frames"]) != frames
            or (video["width"], video["height"]) != size
            or video["avg_frame_rate"] != f"{fps}/1"
            or float(video["start_time"]) != 0
            or abs(float(video["duration"]) - target) > 0.0001):
        raise ValueError(f"{path}: {video['width']}x{video['height']} at {video['avg_frame_rate']}, "
                         f"{video['nb_frames']} frames in {video['duration']}s. "
                         f"Expected {frames} frames in {target:.6f}s.")
    if audio:
        # Only the exported movies are limited-range YUV. The silent
        # intermediates are lossless RGB and must stay full-range.
        tags = ("pix_fmt", "color_range", "color_space", "color_primaries", "color_transfer")
        actual = tuple(video.get(key) for key in tags)
        if actual != ("yuv420p", "tv", "bt709", "bt709", "bt709"):
            raise ValueError(f"{path}: expected limited-range BT.709, got {actual}")
        sound = streams[1]
        if (sound["codec_name"] != "aac" or sound["channels"] != 2
                or sound["sample_rate"] != "48000" or float(sound["start_time"]) != 0
                or abs(float(sound["duration"]) - target) > 0.001):
            raise ValueError(f"{path}: wrong mix or timing")


def ok_png(path, size=(WIDTH, HEIGHT)):
    # A running render can have an incomplete last PNG. Defer that entire cut.
    try:
        with path.open("rb") as file:
            head = file.read(24)
            if (not head.startswith(b"\x89PNG\r\n\x1a\n")
                    or head[16:24] != struct.pack(">II", *size)):
                return False
            file.seek(-len(END_PNG), 2)
            return file.read() == END_PNG
    except (OSError, ValueError):
        return False


def sources(shot):
    yield shot.folder, shot.slug
    if shot.slug == "lagoon":
        yield "titles", "title"
    elif shot.slug == "buoy":
        yield "lettering", "title"


def inputs(work, shot, count):
    count = picture_count(shot, shot.start + count)
    for folder, slug in sources(shot):
        for i in range(shot.first, shot.first + count):
            yield work / folder / f"{slug}-{i:04d}.png"


def push_in(zoom, pivot_y):
    """Fractional crop coordinates keep type steady during moves under a pixel."""
    left, top = "W*.5*" + zoom, f"H*{pivot_y}*" + zoom
    bottom = f"H-H*{1-pivot_y}*" + zoom
    return (f"format=gbrp,perspective=x0='{left}':y0='{top}':x1='W-{left}':y1='{top}':"
            f"x2='{left}':y2='{bottom}':x3='W-{left}':y3='{bottom}':"
            f"eval=frame:interpolation=cubic,format=rgb24")


def treatment(shot):
    if shot.folder == "phone" and shot.slug == "buy":
        # A gentle push on the counter. Accent the actual button press
        # on frame 25, then follow the newly fitted nozzle down the card.
        zoom = "(on*.0012+.012*exp(-pow((on-29)/3.7,2)))"
        return push_in(zoom, .39) + "," + SHOP
    if shot.slug in {"buy", "second"}:
        # Keep the actual sale, balance and cost. Cut on the button press to
        # the card at right so the next cut can match the new tool in hand.
        sale = shot.slug == "buy" and not shot.first
        crop = "1008:567:176:8" if sale else "1216:684:704:62"
        move = push_in("(on*.00138)" if sale else "(on*.00105)", .44)
        return f"crop={crop},{move},scale={WIDTH}:{HEIGHT}:flags=lanczos,setsar=1,{SHOP}"
    if shot.slug == "horizon":
        return "vibrance=intensity=.108,vignette=angle=PI/10"
    return TABLETOP if shot.folder == "reels" else BEACH


def filters(shot, phone=None):
    graph = f"[0:v]format=rgb24,{treatment(shot)},format=rgb24"
    if shot.slug in {"lagoon", "buoy"}:
        graph += "[plate];[plate][1:v]overlay=shortest=1:format=rgb:alpha=straight,format=rgb24"
    if not phone:
        graph += "," + MATTE
    if shot.slug == "lagoon":
        graph += ",fade=t=out:start_frame=140:nb_frames=9"
    if shot.slug == "horizon":
        # A breath after the gag, a six-frame fade up, then hard out on
        # the motor. Never use copies of a moving shot to pad the edit.
        end = phone * FPS if phone else FRAMES
        graph += (f",trim=end_frame={picture_count(shot, end)},fade=t=in:start_frame=0:nb_frames=6,"
                  f"tpad=start_mode=add:start={BLACK_IN}:stop={BLACK_OUT}:stop_mode=add")
    return graph + ",setsar=1[out]"


def conform(work, folder, shot, count, threads, phone=None):
    size = (HEIGHT, WIDTH) if phone else (WIDTH, HEIGHT)
    cache = folder / f"{shot.start:04d}-{shot.slug}.mp4"
    raw = list(inputs(work, shot, count))
    bad = next((p for p in raw if not ok_png(p, size)), None)
    if bad:
        print(f"Waiting for a complete 1080p sequence at {bad}", flush=True)
        return None
    recipe = json.dumps([count, shot.first, filters(shot, phone), [str(p) for p in raw]])
    info = cache.with_suffix(".json")
    latest = max(p.stat().st_mtime_ns for p in raw)
    if (cache.exists() and cache.stat().st_mtime_ns > latest and info.is_file()
            and info.read_text(encoding="utf-8") == recipe):
        check_stream(cache, count, size)
        return cache
    print(f"Conforming {cache.name} ({count} frames)", flush=True)
    temp = cache.with_suffix(".partial.mp4")
    cmd = BASE + ["-filter_complex_threads", threads]
    for subdir, slug in sources(shot):
        cmd += ["-threads", threads, "-framerate", str(FPS), "-start_number", str(shot.first),
                "-i", work / subdir / f"{slug}-%04d.png"]
    run(cmd + ["-filter_complex", filters(shot, phone), "-map", "[out]", "-an", "-frames:v", str(count),
               "-c:v", "libx264rgb", "-preset", "ultrafast", "-crf", "0", "-g", str(FPS),
               "-bf", "0", "-threads", threads, "-pix_fmt", "rgb24", "-video_track_timescale",
               "30000", temp])
    check_stream(temp, count, size)
    temp.replace(cache)
    info.write_text(recipe, encoding="utf-8")
    return cache


def subtitle_filters():
    # The lower matte gives captions a consistent home in every lighting condition.
    for start, stop, words in CAPTIONS:
        yield (f"drawtext=fontfile={FONT}:text='{words}':fontsize=48:fontcolor=0xfffaeb:"
               f"x=(w-tw)/2:y=1053:y_align=baseline:enable='between(n,{start},{stop-1})'")


def timestamp(frame):
    seconds, ms = divmod(round(frame * 1000 / FPS), 1000)
    minutes, s = divmod(seconds, 60)
    return f"00:{minutes:02d}:{s:02d}.{ms:03d}"


def write_track(out, suffix, cues):
    srt, vtt = [], ["WEBVTT\n\n"]
    for i, (start, stop, line) in enumerate(cues, 1):
        span = f"{timestamp(start)} --> {timestamp(stop)}"
        vtt.append(f"{span}\n{line}\n\n")
        srt.append(f"{i}\n{span.replace('.', ',')}\n{line}\n\n")
    out.with_suffix(suffix + ".srt").write_text("".join(srt), encoding="utf-8")
    out.with_suffix(suffix + ".vtt").write_text("".join(vtt), encoding="utf-8")


def write_captions(out, phone=None):
    if not phone:
        write_track(out, ".en", CAPTIONS)
    write_track(out, ".en.sdh", sdh(phone))


def add_sdh(picture, phone=None):
    """Include English SDH as a selectable track, separate from the picture."""
    with TemporaryDirectory(dir=picture.parent) as temp:
        target = Path(temp) / "captioned.mp4"
        write_track(target, ".en.sdh", sdh(phone))
        run(BASE + ["-i", picture, "-i", target.with_suffix(".en.sdh.srt"),
                    "-map", "0:v:0", "-map", "0:a:0", "-map", "1:s:0", "-c", "copy",
                    "-c:s", "mov_text", "-metadata:s:s:0", "language=eng",
                    "-metadata:s:s:0", "handler_name=English SDH", "-disposition:s:0", "default",
                    "-movflags", "+faststart", target])
        sub = probe(target)[-1]
        if (sub["codec_name"] != "mov_text" or sub["tags"]["language"] != "eng"
                or sub["disposition"]["forced"]):
            raise ValueError(f"{target}: English SDH track missing or forced")
        target.replace(picture)


def master(playlist, out, threads, preview, clean, phone=None, embed_sdh=False):
    temp = out.with_suffix(".partial.mp4")
    width, height = (1280, 720) if preview else (WIDTH, HEIGHT)
    mix = MIX
    audio = ["-c:a", "copy"]
    title = TITLE
    frames = FRAMES
    if phone:
        width, height = height, width
        mix = SHORT_MIX
        frames = phone * FPS
        audio = ["-filter:a", f"atrim=end_sample={phone * 48000}", "-c:a", "aac", "-b:a", "320k"]
        title = f"This Beach Sucks | {phone}s"
    # Specify CFR at both ends. With concat, auto sync may otherwise give
    # the last sample zero duration, shortening the video track by a frame.
    chain = [f"setpts=N/({FPS}*TB)", "format=rgb24"]
    if not (clean or phone or embed_sdh):
        chain.extend(subtitle_filters())
    chain += [f"scale={width}:{height}:flags=lanczos:out_range=tv:out_color_matrix=bt709",
              DELIVERY]
    if preview:
        rate = ["-crf", "20", "-maxrate", "6550k", "-bufsize", "10M", "-preset", "fast"]
    else:
        rate = ["-crf", "14", "-maxrate", "33M", "-bufsize", "50M", "-preset", "slow"]
    print(f"Mastering {out.name} at {width}x{height}", flush=True)
    run(BASE + ["-threads", threads, "-filter_threads", threads, "-f", "concat",
                "-i", playlist, "-i", mix, "-map", "0:v", "-map", "1:a", "-vf", ",".join(chain),
                "-c:v", "libx264", *rate, "-r", str(FPS), "-fps_mode", "cfr", "-g", str(2 * FPS), "-threads", threads,
                "-video_track_timescale", "30000", "-color_range", "tv", "-colorspace", "bt709",
                "-color_trc", "bt709", "-color_primaries", "bt709", *audio, "-movflags",
                "+faststart", "-metadata", f"title={title}", "-metadata", "language=eng", temp])
    if embed_sdh:
        add_sdh(temp, phone)
    check_stream(temp, frames, (width, height), audio=True)
    verify(temp, threads)
    temp.replace(out)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path, help="directory containing all of the shot folders")
    parser.add_argument("--phone", type=int, choices=(15, 20), help="portrait cut length in seconds")
    parser.add_argument("--threads", type=int, default=4, help="FFmpeg threads per stage")
    parser.add_argument("--ready", action="store_true", help="cache complete shots and exit")
    parser.add_argument("--out", type=Path, help="destination .mp4 (no raw files are overwritten)")
    subs = parser.add_mutually_exclusive_group()
    subs.add_argument("--clean", action="store_true", help="leave all captions out of the picture")
    subs.add_argument("--sdh", action="store_true", help="embed switchable English SDH, no burned-in text")
    parser.add_argument("--preview", action="store_true", help="encode the smaller 720p version")
    args = parser.parse_args()
    work = args.work.resolve()
    if not args.ready and (args.out is None or args.out.suffix.lower() != ".mp4"):
        parser.error("Pass --ready to prepare or --out name.mp4 to assemble the film")
    if not work.is_dir() or args.threads < 1:
        parser.error("Expected an existing work folder and at least one thread")
    threads = str(args.threads)
    folder = work / ("portrait" if args.phone else "conform")
    folder.mkdir(exist_ok=True)
    parts = [conform(work, folder, shot, stop - shot.start, threads, args.phone)
             for shot, stop in cuts(args.phone)]
    if args.ready:
        print(f"Ready: {sum(p is not None for p in parts)}/{len(parts)} cuts")
        return
    if None in parts:
        sys.exit("Finish the missing shots above before exporting.")
    playlist = folder / (f"edit-{args.phone}.ffconcat" if args.phone else "edit.ffconcat")
    playlist.write_text("ffconcat version 1.0\n" + "".join(f"file {p.name}\n" for p in parts))
    out = args.out.resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    master(playlist, out, threads, args.preview, args.clean, args.phone, args.sdh)
    write_captions(out, args.phone)
    frames = args.phone * FPS if args.phone else FRAMES
    print(f"Exported {frames} frames to {out}")


if __name__ == "__main__":
    main()
