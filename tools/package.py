"""Make desktop playtest archives with the engine and font notices included.

Use Python 3.10+ and Godot 4.7.2 with matching official export templates.
No account, signing credentials or store upload required.
"""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import sys
import zipfile


ROOT = Path(__file__).resolve().parents[1]
TARGETS = {
    "Windows": ("windows/ThisBeachSucks.exe", "Windows-x64"),
    "Linux": ("linux/ThisBeachSucks.x86_64", "Linux-x64"),
    "macOS": ("macos/ThisBeachSucks.zip", "macOS-Universal"),
}


def run_godot(exe, *args):
    log = subprocess.run([exe, "--headless", *args], cwd=ROOT, text=True,
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if log.returncode or "ERROR:" in log.stdout:
        print(log.stdout, file=sys.stderr)
        raise SystemExit(log.returncode or 1)
    for line in log.stdout.splitlines():
        if "WARNING:" in line:
            print(line)


def player_notes(target):
    launch = {
        "Windows": "Extract the folder and run ThisBeachSucks.exe. Keep the .pck beside it.",
        "Linux": "Extract the folder and run ./ThisBeachSucks.x86_64. Keep the .pck beside it.",
        "macOS": "Open This Beach Sucks.app on an Apple silicon or Intel Mac.",
    }
    signing = {
        "Windows": "This Windows playtest is unsigned.",
        "Linux": "The Linux build targets x86-64 with OpenGL 3.3 support.",
        "macOS": "The Mac playtest has an ad-hoc signature and is not notarized.",
    }
    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    guide = readme[readme.index("1. Pick"):readme.index("## Development")]
    return ("THIS BEACH SUCKS\n\n" + launch[target] + "\n" + signing[target] +
            "\n\n" + guide + "Engine and font notices are in the licenses folder.\n")


def archive(target, exported, output):
    name = "This-Beach-Sucks-" + TARGETS[target][1]
    result = output / (name + ".zip")
    tmp = result.with_suffix(".incomplete")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED, compresslevel=5) as z:
        if target == "macOS":
            with zipfile.ZipFile(exported) as source:
                for file in source.infolist():
                    data = source.read(file)
                    file.filename = name + "/" + file.filename
                    z.writestr(file, data)
        else:
            for path in sorted(exported.parent.iterdir()):
                if path.is_file() and path.suffix in [".exe", ".x86_64", ".pck", ".dll", ".so"]:
                    z.write(path, name + "/" + path.name)
        z.writestr(name + "/Play.txt", player_notes(target))
        for file in sorted((ROOT / "licenses").glob("*.txt")):
            z.write(file, name + "/licenses/" + file.name)
    with zipfile.ZipFile(tmp) as z:
        if z.testzip():
            raise SystemExit("Failed to verify " + str(tmp))
        if not any(path.endswith(".pck") for path in z.namelist()):
            raise SystemExit("Game data missing in " + str(tmp))
    tmp.replace(result)
    print(hashlib.sha256(result.read_bytes()).hexdigest(), " ", result.name, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=shutil.which("godot") or "godot4")
    parser.add_argument("--output", type=Path, default=ROOT / "dist")
    parser.add_argument("--target", choices=TARGETS, action="append", help="Repeat to select specific platforms.")
    parser.add_argument("--package-only", action="store_true", help="Use existing exports in build/.")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    if not args.package_only:
        run_godot(args.godot, "--import")
    for target in args.target or TARGETS:
        path = ROOT / "build" / TARGETS[target][0]
        path.parent.mkdir(parents=True, exist_ok=True)
        if not args.package_only:
            run_godot(args.godot, "--export-release", target, str(path))
        archive(target, path, args.output)


if __name__ == "__main__":
    main()
