#!/usr/bin/env python3
"""Runs Angry Turds on a Nexgen: puts the engine's program and its own media beside the game's in run/, and starts it.

    py -3 tools/run.py --nexgen <folder with nexgen.exe and media/engine> [-- arguments for nexgen]

The folder is an unpacked Nexgen release (the version in NEXGEN_VERSION), or a build of the engine. The game's
media is linked, not copied, so with --dev each script reloads as it is saved. run/ is not kept in git.
"""
import argparse
import os
import pathlib
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def link(source, target):
    if target.exists() or target.is_symlink():
        if target.is_dir() and not target.is_symlink():
            # A junction looks like a folder; removing it leaves what it points at.
            os.rmdir(target) if os.path.islink(target) or _is_junction(target) else shutil.rmtree(target)
        else:
            target.unlink()
    if os.name == "nt":
        subprocess.run(["cmd", "/c", "mklink", "/J", str(target), str(source)], check=True, stdout=subprocess.DEVNULL)
    else:
        target.symlink_to(source, target_is_directory=True)


def _is_junction(path):
    try:
        return bool(os.readlink(path))
    except OSError:
        return False


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--nexgen", required=True, help="a Nexgen release or build: nexgen(.exe) and media/engine")
    parser.add_argument("--no-start", action="store_true", help="only make run/")
    parser.add_argument("rest", nargs=argparse.REMAINDER, help="for nexgen, after --")
    args = parser.parse_args()
    nexgen = pathlib.Path(args.nexgen).resolve()
    program = next((nexgen / name for name in ("nexgen.exe", "nexgen") if (nexgen / name).exists()), None)
    if program is None or not (nexgen / "media" / "engine").is_dir():
        sys.exit(f"no nexgen program with media/engine in {nexgen}")
    run = ROOT / "run"
    (run / "media").mkdir(parents=True, exist_ok=True)
    for item in nexgen.iterdir():
        if item.is_file():
            shutil.copy2(item, run / item.name)
    shutil.copytree(nexgen / "media" / "engine", run / "media" / "engine", dirs_exist_ok=True)
    shutil.copy2(ROOT / "media" / "game.json", run / "media" / "game.json")
    link(ROOT / "media" / "angryturds", run / "media" / "angryturds")
    if args.no_start:
        return 0
    rest = args.rest[1:] if args.rest[:1] == ["--"] else args.rest
    return subprocess.call([str(run / program.name)] + rest, cwd=run)


if __name__ == "__main__":
    sys.exit(main())
