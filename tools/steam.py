"""Stage desktop archives and a preview-only SteamPipe manifest locally.

Example with fictional Steamworks IDs:
    python3 tools/steam.py --app-id 1000 --windows 1001 --linux 1002
"""
import argparse
from pathlib import Path
import shutil
import tempfile
import zipfile

if __package__:
    from . import package
else:
    import package

APP = "This Beach Sucks.app"
MAC_EXE = f"{APP}/Contents/MacOS/This Beach Sucks"
PC_PACK = "ThisBeachSucks.pck"
LAUNCH = {"Windows": "ThisBeachSucks.exe", "Linux": "ThisBeachSucks.x86_64", "macOS": APP}


def steam_id(text):
    if not text.isascii() or not text.isdecimal() or not 1 <= int(text) < 2**32:
        raise argparse.ArgumentTypeError("Expected a positive numeric Steamworks ID.")
    return int(text)


def preview(app_id, depots):
    mappings = []
    for system, number in depots.items():
        mappings.append(f'''        "{number}"
        {{
            "FileMapping"
            {{
                "LocalPath" "{system}/*"
                "DepotPath" "."
                "Recursive" "1"
            }}
        }}''')
    sections = "\n".join(mappings)
    return f'''"AppBuild"
{{
    "AppID" "{app_id}"
    "Desc" "This Beach Sucks"
    "Preview" "1"
    "ContentRoot" "../content"
    "BuildOutput" "../output"
    "Depots"
    {{
{sections}
    }}
}}
'''


def unpack(archives, system, folder):
    name = "This-Beach-Sucks-" + package.TARGETS[system][1]
    required = {f"licenses/{p.name}" for p in (package.ROOT / "licenses").glob("*.txt")}
    if system == "macOS":
        required.update({MAC_EXE, f"{APP}/Contents/Info.plist",
                         f"{APP}/Contents/Resources/This Beach Sucks.pck"})
    else:
        required.update({LAUNCH[system], PC_PACK})
    with zipfile.ZipFile(archives / (name + ".zip")) as z:
        for entry in z.infolist():
            if entry.is_dir():
                continue
            root, _, path = entry.filename.partition("/")
            if root != name or "\\" in path or ":" in path or any(
                p in ("", ".", "..") for p in path.split("/")
            ):
                raise ValueError(f"Bad path in {name}: {entry.filename!r}")
            if path == "Play.txt":
                continue
            if path not in required and not (system == "macOS" and path.startswith(APP + "/")):
                raise ValueError(f"Unexpected file in {name}: {path}")
            dest = folder / path
            dest.parent.mkdir(parents=True, exist_ok=True)
            with z.open(entry) as src, dest.open("xb") as target:
                shutil.copyfileobj(src, target)
            if path in required and not entry.file_size:
                raise ValueError(f"Empty file in {name}: {path}")
            if path in (MAC_EXE, LAUNCH["Linux"]) or ((entry.external_attr >> 16) & 0o111):
                dest.chmod(0o755)
            required.discard(path)
    if required:
        raise ValueError(f"Missing files in {name}: {sorted(required)}")
    (folder / "How to play.txt").write_text(package.guide(), encoding="utf-8")


def stage(app_id, depots, archives, destination):
    if not depots or len(set(depots.values())) != len(depots):
        raise ValueError("Choose at least one platform. Each needs its own depot ID.")
    if destination.exists():
        raise ValueError(f"Use a new staging folder. {destination} already exists.")
    destination.parent.mkdir(parents=True, exist_ok=True)
    # Publish the directory only after every requested archive has passed.
    with tempfile.TemporaryDirectory(dir=destination.parent) as tmp:
        base = Path(tmp) / "stage"
        for system in depots:
            unpack(archives, system, base / "content" / system)
        (base / "output").mkdir()
        (base / "scripts").mkdir()
        script = Path("scripts") / f"app_build_{app_id}.vdf"
        (base / script).write_text(preview(app_id, depots), encoding="utf-8")
        base.rename(destination)
    return destination / script


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app-id", type=steam_id, required=True)
    for system in LAUNCH:
        parser.add_argument("--" + system.lower(), type=steam_id, metavar="DEPOT_ID")
    parser.add_argument("--archives", type=Path, default=package.ROOT / "dist")
    parser.add_argument("--output", type=Path, default=package.ROOT / "dist" / "steam")
    args = parser.parse_args()
    depots = {s: getattr(args, s.lower()) for s in LAUNCH if getattr(args, s.lower())}
    try:
        path = stage(args.app_id, depots, args.archives, args.output)
    except (OSError, ValueError, zipfile.BadZipFile) as exc:
        parser.error(str(exc))
    for system in depots:
        print(f"{system} depot {depots[system]} launches {LAUNCH[system]}")
    print(f"Local preview script written to {path}. No files were uploaded.")


if __name__ == "__main__":
    main()
