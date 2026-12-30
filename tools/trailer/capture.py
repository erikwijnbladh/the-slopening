"""Capture the two in-engine units and the transparent lettering from the project."""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
TRIP_MARKER = "Saving staged camera fixtures in "
# Group shots that share setup. Keep the two purchases in their own runs so
# the first always starts on a fresh beach, and the second on the correct trip.
TAKES = {
    "arrival": ("beach", ["island", "sale"], 322),
    "bills": ("beach", ["second"], 29),
    "dig": ("beach", ["tunnel", "boat", "glide", "returning"], 381),
    "treats": ("beach", ["cone"], 31),
    "kaiju": ("park", ["duck"], 178),
    "sweet": ("park", ["sundae"], 84),
    "titles": ("titles", [], 150),
    "horizon": ("horizon", [], 132),
}


def godot(engine, args, marker=""):
    """Fail on script errors even when the frame limit causes a clean exit."""
    process = subprocess.Popen(
        [engine, *args], cwd=ROOT, text=True, encoding="utf-8", errors="replace",
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
    )
    lines = []
    with process:
        for line in process.stdout:
            print(line.rstrip(), flush=True)
            lines.append(line)
    log = "".join(lines)
    if process.returncode or "ERROR:" in log or marker not in log:
        sys.exit(f"Godot failed (exit {process.returncode}, expected {marker!r}).")
    return log


def make_fixtures(engine):
    log = godot(engine, ["--headless", "--fixed-fps", "60", "--quit-after", "35000",
                        "-s", "tests/clear_beach.gd", "--", "capture"],
                "Finished the camera sweep and paid the last haul")
    for line in log.splitlines():
        if line.startswith(TRIP_MARKER):
            return Path(line.removeprefix(TRIP_MARKER).strip())
    sys.exit("No campaign directory in the sweep log.")


def capture(args, name):
    script, keys, expected = TAKES[name]
    if args.audit and script in {"titles", "horizon"}:
        return
    folder = args.work.resolve() / name
    files = [str(folder)]
    if script == "beach":
        files.append(str(args.fixtures or "-"))
    files += keys

    if args.audit:
        flags = ["--headless"]
        files[0] = "audit"
        marker = "Printed 0 frames, 0 errors" if script == "beach" else "collapse "
    else:
        flags = ["--audio-driver", "Dummy", "--disable-vsync", "--windowed",
                 "--resolution", "768x432" if args.proof else "1920x1080"]
        marker = "Printed "
        if args.proof:
            files.append("proof")
        elif script == "beach":
            marker = f"Printed {expected} frames, 0 errors"
        elif script == "horizon":
            marker = " horizon frames"
        elif script == "park":
            marker = f"Printed {keys[0]} {expected} frames"
        else:
            marker = f"Printed {expected} title frames"
    print(f"\nRunning {name}", flush=True)
    godot(args.godot, flags + ["--fixed-fps", "30", "--quit-after", "6000",
          "-s", f"tools/trailer/{script}.gd", "--", *files], marker)
    if script == "horizon" and not args.proof:
        for i in range(expected):
            frame = folder / f"horizon-{i:04d}.png"
            if not frame.is_file():
                sys.exit(f"Missing frame {frame}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("work", type=Path, help="directory for the shot folders")
    parser.add_argument("--godot", default=shutil.which("godot") or "godot4")
    parser.add_argument("--skip-import", action="store_true")
    parser.add_argument("--fixtures", type=Path, help="reuse the campaign directory from a previous sweep")
    parser.add_argument("--only", choices=TAKES, nargs="+", help="capture selected shot folders")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--proof", action="store_true", help="write only key frames in work/proof")
    mode.add_argument("--audit", action="store_true", help="check the gameplay headlessly, without PNGs")
    args = parser.parse_args()
    if args.proof:
        args.work = args.work / "proof"
    if not args.skip_import:
        godot(args.godot, ["--headless", "--import"])
    names = args.only or TAKES.keys()
    if set(names) & {"bills", "dig", "treats"}:
        if not args.fixtures:
            args.fixtures = make_fixtures(args.godot)
        args.fixtures = args.fixtures.resolve()
        for n in range(1, 72):
            path = args.fixtures / f"trip-{n:03d}.sav"
            if not path.is_file():
                parser.error(f"Missing trip {path}. Run without --fixtures to make a fresh set.")
        print(f"Campaign directory for --fixtures: {args.fixtures}", flush=True)
    for name in names:
        capture(args, name)


if __name__ == "__main__":
    main()
