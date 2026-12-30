"""Check every presentation timestamp and flag frozen pictures in a finished cut."""
import argparse
from fractions import Fraction
import json
from pathlib import Path
import subprocess

if __package__:
    from .timeline import BLACK_IN, BLACK_OUT, FPS, FRAMES
else:
    from timeline import BLACK_IN, BLACK_OUT, FPS, FRAMES


def check_times(info, fps=FPS):
    stream, = info["streams"]
    n = int(stream["nb_frames"])
    delta = Fraction(1, fps) / Fraction(stream["time_base"])
    packets = sorted((int(p["pts"]), int(p["duration"])) for p in info["packets"])
    if Fraction(stream["avg_frame_rate"]) != fps or len(packets) != n:
        raise ValueError(f"{n} frames but {len(packets)} video packets at {stream['avg_frame_rate']}")
    for i, sample in enumerate(packets):
        if sample != (i * delta, delta):
            raise ValueError(f"Uneven presentation at frame {i}, packet {sample}")
    return n


def check_changes(peaks, n, fps=FPS):
    """The first frame of the ascent fades up from black. Its frame 0 is black too."""
    if len(peaks) != n - 1:
        raise ValueError(f"Decoded {len(peaks) + 1} pictures, expected {n}.")
    black = set()
    if fps not in (FPS, 2 * FPS):
        raise ValueError(f"Unsupported cut rate {fps}")
    rate = fps // FPS
    if n in (FRAMES * rate, 20 * fps, 5 * fps):
        start = n - 5 * fps
        # The full film fades to black on its last title frame, so the
        # first black frame of the tease is already a stationary pair.
        first = start if n == FRAMES * rate else start + 1
        black.update(range(first, start + BLACK_IN * rate + 1))
        black.update(range(n - BLACK_OUT * rate + 1, n))
    frozen = [i for i, peak in enumerate(peaks, 1) if peak < 2 and i not in black]
    if frozen:
        raise ValueError(f"Check frame pairs ending on {frozen}.")
    return n - 1 - len(black)


def verify(path, threads=2):
    get = subprocess.check_output
    data = get(["ffprobe", "-loglevel", "error", "-select_streams", "v:0", "-show_entries",
                "stream=time_base,avg_frame_rate,nb_frames,width,height:packet=pts,duration",
                "-of", "json", path])
    info = json.loads(data)
    stream = info["streams"][0]
    fps = 2 * FPS if Fraction(stream["avg_frame_rate"]) == 2 * FPS else FPS
    n = check_times(info, fps)
    size = "320:180" if stream["width"] > stream["height"] else "180:320"
    # Check the decoded image too. A held frame can have a perfectly good timestamp.
    graph = (f"scale={size}:flags=area,format=yuv420p,tblend=all_mode=difference,"
             "signalstats,metadata=print:key=lavfi.signalstats.YMAX:file=-")
    meta = get(["ffmpeg", "-nostdin", "-v", "error", "-xerror", "-threads", str(threads),
                "-filter_threads", "1", "-i", path, "-map", "0:v:0", "-an", "-threads", "1",
                "-vf", graph, "-f", "null", "-"], text=True)
    changes = [int(x.split("=")[1]) for x in meta.splitlines() if x.startswith("lavfi.signalstats.YMAX=")]
    tested = check_changes(changes, n, fps)
    print(f"{path.name} · {n} evenly spaced pictures · {tested} moving pairs checked")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("movie", type=Path, nargs="+")
    for movie in parser.parse_args().movie:
        verify(movie)
