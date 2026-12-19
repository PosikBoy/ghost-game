"""Run project checks from the Makefile. Keep the editor import serial."""
import argparse
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / ".agents/skills/ghost-run/scripts"))
import godot


def scripts() -> list[str]:
    files = []
    for path, folders, names in os.walk("."):
        if ".gdignore" in names:
            folders.clear()
            continue
        folders[:] = [f for f in folders if not f.startswith(".") and f != "addons"]
        files.extend(str(Path(path, name)) for name in names if name.endswith(".gd"))
    if not files:
        raise ValueError("No project GDScript files found")
    return sorted(files)


def run_suite(name: str, update: bool = False) -> None:
    options = ["--headless"]
    if name == "screenshots":
        options = ["--audio-driver", "Dummy", "--resolution", "320x240",
                   "--rendering-method", "gl_compatibility"]
    cmd = [godot.find_engine(), "--path", str(ROOT), *options, "--fixed-fps", "60",
           "--script", "res://tests/test_runner.gd", "--", name]
    if update:
        cmd.append("--update")
    log = godot.checked(cmd, timeout=60)
    if not re.search(rf"^Results: {name} [1-9]\d* passed, 0 failed$", log, re.M):
        raise ValueError(f"No successful {name} summary")
    if name == "screenshots":
        marker = "Recording " if update else "Matched "
        frames = [line for line in log.splitlines() if line.startswith(marker)]
        if not frames or len(frames) != len(set(frames)):
            raise ValueError("Expected at least one frame and unique snapshot names")
        print(f"Frames: {len(frames)}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=["lint", "format", "test", "unit", "functional",
                                           "screenshots", "update-screenshots", "smoke"])
    parser.add_argument("--imported", action="store_true")
    args = parser.parse_args()
    target = args.target
    if target in ("lint", "format"):
        files = scripts()
        if target == "lint":
            godot.checked(["gdlint", *files])
            godot.checked(["gdformat", "--check", *files])
        else:
            godot.checked(["gdformat", *files])
        return

    launcher = [sys.executable, godot.__file__]
    if not args.imported:
        godot.checked([*launcher, "check" if target == "test" else "import"], timeout=180)
    if target in ("smoke", "test"):
        main_scene = re.search(r'(?m)^run/main_scene\s*=\s*"[^"]+"', Path("project.godot").read_text())
        scene = [] if main_scene else ["tests/fixtures/lamp.tscn"]
        print("Smoke:", scene[0] if scene else "project main scene", flush=True)
        godot.checked([*launcher, "smoke", *scene])
    if target == "test":
        run_suite("unit")
        run_suite("functional")
    elif target != "smoke":
        run_suite("screenshots" if target == "update-screenshots" else target,
                  update=target == "update-screenshots")


if __name__ == "__main__":
    os.chdir(ROOT)
    try:
        main()
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        sys.exit(str(error))
