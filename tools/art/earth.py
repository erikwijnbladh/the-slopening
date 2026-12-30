"""Convert geographic polygons to a signed coastal distance field for Godot.

Requires NumPy and SciPy. Fetch Natural Earth's public domain land and lakes
shapefiles as described in licenses/Natural-Earth.txt. From the project root:

python3 tools/art/earth.py /path/to/land.zip /path/to/lakes.zip /tmp/fields.bin
godot --headless -s tools/art/earth.gd -- /tmp/fields.bin
godot --headless -s tools/globe.gd

Longitudes on the seam are adjacent. Each sample stores distance to the
nearest beach, a mountain weight and an arid climate weight, in that order.
Relief and biomes are deliberately exaggerated for a tabletop-sized globe.
"""
import argparse
import struct
from pathlib import Path
from zipfile import ZipFile

import numpy as np
from scipy.ndimage import distance_transform_edt


WIDTH, HEIGHT = 2048, 1024
LON = np.linspace(-180 + 180 / WIDTH, 180 - 180 / WIDTH, WIDTH)[None, :]
LAT = np.linspace(90 - 90 / HEIGHT, -90 + 90 / HEIGHT, HEIGHT)[:, None]

# Hand-placed ranges, loosely following continental divides.
SPINES = [
    (3.4, [(-161, 62), (-141, 63), (-125, 53), (-116, 43), (-109, 38), (-107, 28), (-97, 17)]),
    (1.7, [(-69, 46), (-80, 38), (-85, 34)]),
    (2.7, [(-74, 10), (-78, -2), (-74, -12), (-67, -23), (-70, -34), (-72, -50)]),
    (1.6, [(7, 45), (11, 47), (15, 47)]),
    (2.4, [(6, 60), (16, 68), (25, 70)]),
    (1.3, [(-6, 31), (1, 35), (7, 36)]),
    (2.0, [(37, 10), (40, 6), (36, 0), (33, -10)]),
    (2.1, [(41, 42), (52, 39), (62, 35), (69, 35)]),
    (3.5, [(68, 34), (75, 35), (85, 30), (95, 29), (102, 24)]),
    (2.2, [(79, 41), (90, 47), (104, 49), (112, 52)]),
    (1.6, [(131, 33), (140, 38), (144, 44)]),
    (1.6, [(146, -19), (150, -30), (147, -37)]),
    (1.7, [(167, -46), (174, -41)]),
    (2.2, [(138, -5), (148, -8)]),
]
DESERTS = [
    (8, 23, 36, 12), (31, 24, 21, 12), (47, 22, 16, 12), (54, 31, 17, 7),
    (75, 41, 25, 7), (101, 42, 18, 8), (134, -25, 21, 14), (19, -24, 10, 12),
    (-111, 32, 13, 11), (-69, -25, 6, 14), (-67, -45, 7, 8),
]


def rings(path):
    with ZipFile(path) as files:
        buf = files.read(next(n for n in files.namelist() if n.endswith(".shp")))
    index = 100
    while index < len(buf):
        _, words = struct.unpack_from(">ii", buf, index)
        index += 8
        data = buf[index:index + words * 2]
        index += len(data)
        kind, count, size = struct.unpack_from("<i32xii", data)
        if kind != 5:
            raise ValueError(f"Expected Polygon, got record type {kind}")
        cuts = struct.unpack_from(f"<{count}i", data, 44) + (size,)
        points = np.frombuffer(data, dtype="<f8", offset=44 + 4 * count).reshape(-1, 2)
        yield [points[i:j] for i, j in zip(cuts, cuts[1:])]


def occupancy(path):
    mask = np.zeros((HEIGHT, WIDTH), dtype=bool)
    for polygon in rings(path):
        # Even-odd fill per feature, including interior rings.
        spans = {}
        for ring in polygon:
            for (x, y), (a, b) in zip(ring, ring[1:]):
                for row in np.flatnonzero((LAT >= min(y, b)) & (LAT < max(y, b))):
                    crossing = x + (a - x) * ((LAT[row, 0] - y) / (b - y))
                    spans.setdefault(row, []).append(LON[0].searchsorted(crossing))
        for row, cuts in spans.items():
            cuts.sort()
            assert len(cuts) % 2 == 0
            for i, j in zip(cuts[::2], cuts[1::2]):
                mask[row, i:j] = True
    return mask


def relief():
    height = np.zeros((HEIGHT, WIDTH))
    for scale, spine in SPINES:
        for (x, y), (a, b) in zip(spine, spine[1:]):
            dx, dy = a - x, b - y
            u = np.clip(((LON - x) * dx + (LAT - y) * dy) / (dx * dx + dy * dy), 0, 1)
            dist2 = (LON - x - u * dx) ** 2 + (LAT - y - u * dy) ** 2
            height = np.maximum(height, np.exp(-dist2 / (scale * scale)))
    return height


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("land", "lakes", "output"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    land = occupancy(args.land) & ~occupancy(args.lakes)
    area = np.average(land, weights=np.broadcast_to(np.cos(np.deg2rad(LAT)), land.shape))
    print(f"Land accounts for {area:.1%} of the surface.")
    assert .275 < area < .305
    pad = 64
    tiled = np.pad(land, ((0, 0), (pad, pad)), mode="wrap")
    coast = (distance_transform_edt(tiled) - distance_transform_edt(~tiled))[:, pad:-pad]
    dry = np.zeros_like(coast)
    for x, y, w, h in DESERTS:
        dry = np.maximum(dry, np.exp(-((LON - x) / w) ** 2 - ((LAT - y) / h) ** 2))
    fields = np.stack((.5 + coast / (2 * pad), relief(), dry), axis=2)
    np.rint(np.clip(fields, 0, 1) * 255).astype("uint8").tofile(args.output)


if __name__ == "__main__":
    main()
