"""The trailer's cut list. All frame numbers are at 30 Hz, end exclusive."""
from dataclasses import dataclass

FPS = 30
FRAMES = 49 * FPS
BLACK_IN, BLACK_OUT = 10, 8
SCOPE = 84
WIDTH, HEIGHT = 1920, 1080


@dataclass(frozen=True)
class Shot:
    start: int
    folder: str
    slug: str
    first: int = 0


SHOTS = (
    Shot(0, "arrival", "island"),
    Shot(68, "reels", "duck", 1),
    Shot(128, "reels", "reverse", 2),
    Shot(181, "arrival", "first"),
    Shot(273, "reels", "gauge", 1),
    Shot(301, "arrival", "shack", 2),
    Shot(346, "arrival", "buy"),
    Shot(377, "arrival", "buy", 31),
    Shot(406, "arrival", "sweeper"),
    Shot(456, "bills", "second"),
    Shot(481, "reels", "leaf"),
    Shot(496, "reels", "pump"),
    Shot(511, "reels", "bug"),
    Shot(542, "dig", "tunnel"),
    Shot(620, "dig", "glide", 14),
    Shot(709, "dig", "boat"),
    Shot(781, "treats", "cone", 2),
    Shot(809, "sweet", "sundae-fall", 2),
    Shot(865, "reels", "mascot"),
    Shot(900, "kaiju", "giant"),
    Shot(960, "kaiju", "aim"),
    Shot(992, "kaiju", "duck-fall"),
    Shot(1063, "dig", "returning"),
    Shot(1170, "reels", "lagoon"),
    Shot(1320, "horizon", "horizon"),
)

# Faster, dialogue-free cut. The same 15-second edit can lead into the
# 5-second tease. Every camera and the lettering are staged in portrait.
PORTRAIT = (
    Shot(0, "phone", "first", 8),
    Shot(51, "phone", "shack", 6),
    Shot(74, "phone", "buy", 6),
    Shot(123, "phone", "sweeper", 5),
    Shot(158, "phone", "tunnel", 29),
    Shot(208, "reels", "spring", 2),
    Shot(240, "tower", "giant", 6),
    Shot(282, "tower", "aim", 5),
    Shot(309, "tower", "duck-fall"),
    Shot(379, "reels", "buoy"),
    Shot(450, "flight", "horizon"),
)

CAPTIONS = (
    (17, 66, "Welcome to paradise."),
    (72, 112, "A friendly reminder"),
    (113, 177, "to leave nothing behind."),
    (1231, 1306, "We meant your towels."),
)


# Optional English SDH cues. Don't give the joke away before the
# announcement, the answering roar or the last little motor sound.
ASCENT_SOUNDS = (
    (10, 52, "[Waves and gulls]"),
    (55, 96, "[Wind fades away]"),
    (111, 142, "[Motor clicks on]"),
)

CINEMA_SDH = (
    (9, 68, "[Chime and surf]\n" + CAPTIONS[0][2]),
    *CAPTIONS[1:3],
    (179, 226, "[Vacuum whirs. Duck squeaks.]"),
    (234, 278, "[Sand rattles in the hose]"),
    (289, 321, "[Bin dings]"),
    (346, 376, "[Till rings]"),
    (378, 414, "[Coins clatter]"),
    (431, 472, "[Faint squeak]"),
    (481, 523, "[Nozzles click into place]"),
    (529, 583, "[Motor roars to life]"),
    (601, 690, "[Orchestra builds over the roar]"),
    (719, 772, "[Crash, then a bell]"),
    (782, 817, "[Three pops]"),
    (821, 858, "[Rumbling]"),
    (870, 899, "[Tiny squeak]"),
    (906, 955, "[Deep answering roar]"),
    (962, 991, "[Motor whines]"),
    (994, 1054, "[Boom! Sand crashes down.]"),
    (1067, 1143, "[Music swells. Coins spill.]"),
    (1171, 1227, "[Splash, then a click]"),
    (CAPTIONS[-1][0], 1291, CAPTIONS[-1][2]),
    (1297, 1323, "[Squeak]"),
)

SHORT_SDH = (
    (1, 44, "[Whirring. Duck squeaks.]"),
    (45, 73, "[Coin chimes]"),
    (74, 120, "[Till rings. Coins clatter.]"),
    (123, 156, "[Nozzle clicks on]"),
    (158, 206, "[Motor roars]"),
    (211, 238, "[Tiny squeak]"),
    (243, 280, "[Deep answering roar]"),
    (282, 307, "[Motor whines]"),
    (309, 370, "[Boom! Sand crashes down.]"),
    (379, 416, "[Splash, then a click]"),
    (426, 450, "[Squeak]"),
)


def sdh(phone=None):
    if phone not in (15, 20, None):
        raise ValueError("The portrait cuts run 15 or 20 seconds")
    yield from (SHORT_SDH if phone else CINEMA_SDH)
    if phone != 15:
        start = (phone * FPS if phone else FRAMES) - 5 * FPS
        for first, last, words in ASCENT_SOUNDS:
            yield start + first, start + last, words


def picture_count(shot, stop):
    """Count photographed frames. Only the very last shot has black leader and tail."""
    length = stop - shot.start
    return length - BLACK_IN - BLACK_OUT if shot.slug == "horizon" else length


def cuts(phone=None):
    if phone not in (None, 15, 20):
        raise ValueError("The portrait cuts run 15 or 20 seconds")
    shots = PORTRAIT if phone else SHOTS
    end = phone * FPS if phone else FRAMES
    for index, shot in enumerate(shots):
        if shot.start >= end:
            break
        stop = shots[index + 1].start if index + 1 < len(shots) else end
        yield shot, stop


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--phone", type=int, choices=(15, 20), help="portrait cut length in seconds")
    for shot, stop in cuts(parser.parse_args().phone):
        count = picture_count(shot, stop)
        print(f"{shot.start/FPS:6.2f}s  {shot.start:04d}..{stop-1:04d}  "
              f"{shot.folder}/{shot.slug}  {shot.first:04d}..{shot.first+count-1:04d}")
