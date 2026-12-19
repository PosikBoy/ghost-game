"""Local Godot launcher and headless checks for Ghost Game."""
from __future__ import annotations

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

SKILLS = Path(__file__).resolve().parents[2]
ROOT = SKILLS.parents[1]
ERROR = re.compile(r"^\s*(?:SCRIPT ERROR|ERROR|Parse Error|SHADER ERROR):", re.MULTILINE)


def find_engine() -> str:
    configured = os.environ.get("GODOT_BIN")
    candidates = [configured] if configured else [
        "godot", "godot4", "/Applications/Godot.app/Contents/MacOS/Godot",
        "~/Applications/Godot.app/Contents/MacOS/Godot",
    ]
    for candidate in candidates:
        path = shutil.which(os.path.expanduser(candidate))
        if path:
            return str(Path(path).absolute())
    raise ValueError("Godot not found. Set GODOT_BIN to the editor executable.")


def checked(command: list[str], timeout: int = 120) -> str:
    result = subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, errors="replace",
                            timeout=timeout)
    print(result.stdout, end="", flush=True)
    if result.returncode or ERROR.search(result.stdout):
        raise SystemExit(result.returncode or 1)
    return result.stdout


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["doctor", "editor", "import", "check", "smoke", "run"])
    parser.add_argument("scene", nargs="?", help="Project-relative scene or res:// path")
    args = parser.parse_args()
    if args.scene and args.mode not in ("smoke", "run"):
        parser.error("Only run and smoke accept a scene")
    config = (ROOT / "project.godot").read_text(encoding="utf-8")
    main_scene = re.search(r'(?m)^run/main_scene\s*=\s*"([^"]+)"', config)
    engine = find_engine()
    print(f"Godot: {engine}\nProject: {ROOT}", flush=True)
    version = checked([engine, "--version"], timeout=10)
    features = re.search(r'(?m)^config/features\s*=\s*PackedStringArray\("(\d+\.\d+)"', config)
    if features and not version.strip().startswith(features[1] + "."):
        raise ValueError(f"Expected Godot {features[1]}. Check GODOT_BIN before importing.")
    if args.mode == "doctor":
        print("Main scene:", main_scene[1] if main_scene else "not configured")
        return 0

    base = [engine, "--path", str(ROOT)]
    headless = base + ["--headless"]
    if args.mode == "editor":
        return subprocess.call(base + ["--editor"], cwd=ROOT)
    if args.mode in ("import", "check"):
        if args.mode == "check":
            validator = SKILLS / "godot-nodes-scenes/scripts/check_godot_project.py"
            checked([sys.executable, str(validator), str(ROOT)])
        checked(headless + ["--import"])
        if args.mode == "check":
            compiler = SKILLS / "godot-gdscript/assets/check_scripts_compile.gd"
            log = checked(headless + ["--script", str(compiler)])
            summary = re.search(r"scripts checked: (\d+), broken: 0\b", log)
            if not summary:
                raise ValueError("No successful compilation summary.")
            if int(summary[1]) == 0:
                print("No game scripts yet. Only project structure and import were checked.")
        return 0

    target: list[str] = []
    if args.scene:
        scene = (ROOT / args.scene.removeprefix("res://")).resolve()
        if not scene.is_relative_to(ROOT) or not scene.is_file() or scene.suffix not in (".tscn", ".scn"):
            raise ValueError("Expected an existing .tscn or .scn inside the project.")
        target = ["--scene", "res://" + scene.relative_to(ROOT).as_posix()]
    elif not main_scene:
        raise ValueError("No run/main_scene in project.godot. Supply a scene or use editor.")
    if args.mode == "smoke":
        checked(headless + ["--quit-after", "120"] + target)
        return 0
    return subprocess.call(base + target, cwd=ROOT)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        print(error, file=sys.stderr)
        sys.exit(2)
