"""Reserve cards in the primary worktree so parallel worktrees see one queue."""
import argparse
import datetime
import fcntl
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile


def git(*args: str) -> str:
    return subprocess.check_output(["git", *args], text=True).strip()


def task_id(value: str) -> str:
    match = re.fullmatch(r"([A-Z]+)-?([0-9]+)", value.strip().upper())
    if not match:
        raise argparse.ArgumentTypeError("Use a task ID such as P07 or DEMO-4")
    prefix, digits = match.groups()
    number = digits.lstrip("0") or "0"
    if prefix in ("P", "R"):
        return prefix + number.zfill(2)
    return f"{prefix}-{number}"


def chat_owner() -> str:
    thread = os.environ.get("CODEX_THREAD_ID", "")
    if not re.fullmatch(r"[a-fA-F0-9]{8}(?:-[a-fA-F0-9]+)*", thread):
        return ""
    tag = hashlib.blake2s(thread.lower().encode(), digest_size=10).hexdigest()
    return f"Codex · разработчик {tag}"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("task", type=task_id, help="P07, R01, DEMO-4")
    parser.add_argument(
        "owner", nargs="?", default=chat_owner(),
        help="Agent name. Defaults to the current Codex chat.",
    )
    parser.add_argument("scope", help="What is being worked on")
    parser.add_argument(
        "--status",
        choices=["В работе", "На проверке", "Заблокировано", "Завершено", "Свободно"],
        default="В работе",
    )
    args = parser.parse_args()
    task = args.task
    if not args.owner.strip():
        parser.error("Provide an owner explicitly when CODEX_THREAD_ID is unavailable")
    root = Path(git("worktree", "list", "--porcelain").splitlines()[0].removeprefix("worktree "))
    branch = git("branch", "--show-current") or git("rev-parse", "--short", "HEAD")
    path = root / "docs/product-decisions/tasks/OWNERS.md"
    fields = [task, args.owner.strip(), branch, args.status, args.scope.strip(),
              datetime.datetime.now().astimezone().isoformat(timespec="minutes")]
    if any(not value or any(c in value for c in "|\n\r") for value in fields):
        parser.error("Use nonempty, single-line fields without pipes")
    lock = root / ".artifacts" / "ghost-owners.lock"
    lock.parent.mkdir(exist_ok=True)
    with lock.open("a") as stream:
        fcntl.flock(stream, fcntl.LOCK_EX)
        lines = path.read_text(encoding="utf-8").splitlines()
        index = len(lines)
        for i, line in enumerate(lines):
            key = line.split("|", 2)[1].strip() if line.startswith("|") else ""
            if re.fullmatch(r"[A-Za-z]+-?[0-9]+", key) and task_id(key) == task:
                if index != len(lines):
                    parser.error(f"Multiple assignments for {task}. Resolve the duplicate first")
                index = i
        row = "| " + " | ".join(fields) + " |"
        if index < len(lines):
            old = [x.strip() for x in lines[index].split("|")]
            if len(old) != 8:
                parser.error(f"Invalid assignment row: {lines[index]}")
            if old[4] != "Свободно" and old[2] != fields[1]:
                parser.error(f"Already assigned: {lines[index]}")
            lines[index] = row
        else:
            lines.append(row)
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as tmp:
            tmp.write("\n".join(lines) + "\n")
        os.replace(tmp.name, path)
        print(path, row, sep="\n")


if __name__ == "__main__":
    main()
