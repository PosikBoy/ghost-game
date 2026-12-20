"""Run project checks from the Makefile. Keep the editor import serial."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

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
    timeout = {"unit": 60, "functional": 120, "screenshots": 300}[name]
    log = godot.checked(cmd, timeout=timeout)
    if not re.search(rf"^Results: {name} [1-9]\d* passed, 0 failed$", log, re.M):
        raise ValueError(f"No successful {name} summary")
    if name == "screenshots":
        marker = "Recording " if update else "Matched "
        frames = [line for line in log.splitlines() if line.startswith(marker)]
        if not frames or len(frames) != len(set(frames)):
            raise ValueError("Expected at least one frame and unique snapshot names")
        print(f"Frames: {len(frames)}")


def require_start(log: str) -> None:
    if "Ghost Game ready: kitchen" not in log:
        raise ValueError("Main did not reach the kitchen")


def build(target: str) -> None:
    engine = godot.find_engine()
    standard = target == "build"
    out = ROOT / ".artifacts/build" / ("ghost-game.pck" if standard else "ghost-game.x86_64")
    out.parent.mkdir(parents=True, exist_ok=True)
    export = "--export-pack" if standard else "--export-debug"
    godot.checked([engine, "--headless", "--path", str(ROOT), export, "Linux", str(out)])
    if not out.is_file() or not out.stat().st_size:
        raise ValueError(f"No export: {out}")
    with tempfile.TemporaryDirectory() as isolated:
        copy = shutil.copy2(out, isolated)
        command = [engine, "--main-pack", copy] if standard else [copy]
        for locale, title in (("en", "Kitchen No. 1"), ("ru", "Кухня № 1")):
            result = subprocess.run(
                [*command, "--headless", "--fixed-fps", "60", "--quit-after", "120", "--", locale],
                cwd=isolated, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=60,
            )
            print(result.stdout, end="")
            if result.returncode or godot.ERROR.search(result.stdout):
                raise SystemExit(result.returncode or 1)
            require_start(result.stdout)
            if f"kitchen / {title}" not in result.stdout:
                raise ValueError(f"Missing packaged translation for {locale}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=["lint", "format", "test", "unit", "functional",
                                           "screenshots", "update-screenshots", "smoke", "build", "linux"])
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
        print("Smoke: project main scene", flush=True)
        require_start(godot.checked([*launcher, "smoke"]))
    if target in ("build", "linux"):
        build(target)
        return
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
