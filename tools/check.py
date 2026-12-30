"""Run headless Godot checks, including explicit completion markers.

Use --full to cover three shopping strategies and camera sweeps on the beach and in space.
Godot can exit with status 0 after a script error, so check the output too.
"""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
# A marker is required even if Godot hits the frame limit with a zero exit.
CASES = {
    "grid": "Globe topology verified",
    "cosmos": "Deep space verified",
    "outer": "Deep space flight: 0 failures.",
    "flight": "Orbital flight: 0 failures.",
    "orbit": "Vacuumed the whole solar route",
    "targets": "Deep hold and direct landmark hits: 0 failures.",
    "route": "Camera route: 0 failures.",
    "terrain": "Terrain checks passed",
    "chunks": "Camera sees through a retired chunk immediately",
    "settling": "whole shelf collected exactly once",
    "aim": "Minimum reticle clearance",
    "first_trip": "First trip: 0 failures.",
    "shop": "Shop previews: 0 failures.",
    "travel": "Beach boots: 0 failures.",
    "pages": "Menus and persistence: 0 failures.",
    "keys": "Keyboard controls: 0 failures.",
    "relaunch": "Save slots and relaunch: 0 failures.",
    "ball": "Beach ball: 0 failures.",
    "finale": "Final sweep: 0 failures.",
    "sculptures": "Sand sculptures: 0 failures.",
    "park": "Sculpture park: 0 failures.",
    "economy": "FINAL ",
    "clear_beach": "Finished the camera sweep and paid the last haul",
}


def run(engine, name, args, marker="", verbose=False):
    started = time.monotonic()
    print(f"Running {name}…", flush=True)
    try:
        log = subprocess.run(
            [engine, "--headless", *args], cwd=ROOT, timeout=1800,
            text=True, encoding="utf-8", errors="replace",
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        )
    except subprocess.TimeoutExpired:
        raise SystemExit(f"Timed out while running {name}") from None
    if log.returncode or "ERROR:" in log.stdout or marker not in log.stdout:
        print(log.stdout, file=sys.stderr)
        if marker and marker not in log.stdout:
            print(f"Missing completion marker {marker!r}", file=sys.stderr)
        raise SystemExit(f"Failed {name} (exit {log.returncode})")
    for line in log.stdout.splitlines():
        if verbose or "WARNING:" in line or (marker and marker in line) or "Camera sweep:" in line:
            print("  " + line.strip())
    print(f"  Passed in {time.monotonic()-started:.1f}s", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=shutil.which("godot") or "godot4")
    parser.add_argument("--skip-import", action="store_true", help="Use assets already imported.")
    parser.add_argument("--verbose", action="store_true")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--full", action="store_true", help="Include the much longer campaign tests.")
    group.add_argument("--only", choices=CASES, nargs="+", help="Run specific tests.")
    args = parser.parse_args()
    if not args.skip_import:
        run(args.godot, "import", ["--import"], verbose=args.verbose)
    count = 0
    for name, marker in CASES.items():
        long = name in ("economy", "clear_beach", "route")
        if args.only and name not in args.only:
            continue
        if not args.only and long and not args.full:
            continue
        variants = {"economy": ["0", "1", "2"], "finale": ["", "skip", "still"],
                    "orbit": ["", "cheapest"], "outer": ["", "still"]}
        for option in variants.get(name, [""]):
            flags = ["--fixed-fps", "60", "--quit-after", "35000" if long else "6000",
                     "-s", f"tests/{name}.gd"]
            if option:
                flags += ["--", option]
            run(args.godot, f"{name} {option}".rstrip(), flags, marker, args.verbose)
            count += 1
    print(f"All {count} checks passed.")


if __name__ == "__main__":
    main()
