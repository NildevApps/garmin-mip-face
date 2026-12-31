#!/usr/bin/env python3

import argparse
import shutil
import string
import sys
from pathlib import Path


def resolve_garmin_apps_path(base: Path) -> Path | None:
    if not base.exists():
        return None

    candidates = [
        base / "GARMIN" / "APPS",
        base / "Garmin" / "Apps",
        base / "APPS",
        base / "Apps",
    ]
    for candidate in candidates:
        if candidate.is_dir():
            return candidate

    return None


def find_garmin_apps_in_tree(root: Path, depth: int = 0, max_depth: int = 4) -> Path | None:
    if depth > max_depth or not root.exists() or not root.is_dir():
        return None

    direct = resolve_garmin_apps_path(root)
    if direct:
        return direct

    try:
        children = list(root.iterdir())
    except (PermissionError, OSError):
        return None

    for child in children:
        if not child.is_dir():
            continue
        found = find_garmin_apps_in_tree(child, depth + 1, max_depth)
        if found:
            return found

    return None


def candidate_roots(mount: str | None) -> list[Path]:
    if mount:
        return [Path(mount).expanduser()]

    roots: list[Path] = []
    if sys.platform == "win32":
        for letter in string.ascii_uppercase:
            roots.append(Path(f"{letter}:/"))
    else:
        roots.extend([
            Path("/Volumes"),
            Path("/media"),
            Path("/run/media"),
            Path("/mnt"),
        ])

    return roots


def discover_watch(mount: str | None) -> tuple[Path | None, list[Path]]:
    roots = candidate_roots(mount)
    searched: list[Path] = []

    for root in roots:
        if not root.exists():
            continue

        searched.append(root)

        apps = resolve_garmin_apps_path(root)
        if apps:
            return apps, searched

        apps = find_garmin_apps_in_tree(root, max_depth=4)
        if apps:
            return apps, searched

    return None, searched


def main() -> int:
    parser = argparse.ArgumentParser(description="Copy a Garmin PRG watch face to GARMIN/APPS")
    parser.add_argument("--prg-path", default="bin/MipFace.prg")
    parser.add_argument("--mount", help="Explicit watch mount/root path")
    args = parser.parse_args()

    prg = Path(args.prg_path).expanduser().resolve()
    if not prg.is_file():
        print(f"PRG not found: {prg}", file=sys.stderr)
        return 1
    if prg.stat().st_size == 0:
        print(f"PRG is empty: {prg}", file=sys.stderr)
        return 1

    apps, searched = discover_watch(args.mount)
    if not apps:
        scanned = ", ".join(sorted({str(path) for path in searched})) if searched else "none"
        print(f"GARMIN/APPS was not found. Scanned roots: {scanned}.", file=sys.stderr)
        print("Connect the watch in storage mode or pass --mount /path/to/watch.", file=sys.stderr)
        return 1

    target = apps / prg.name
    try:
        shutil.copy2(prg, target)
    except OSError as exc:
        print(f"Could not copy PRG to {target}: {exc}", file=sys.stderr)
        return 1

    if not target.is_file() or target.stat().st_size != prg.stat().st_size:
        print(f"Copy verification failed: {target}", file=sys.stderr)
        return 1

    print(f"Installed {prg.name} at {target}")
    print("Safely eject the watch, reconnect it if needed, then select the watch face on the device.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
