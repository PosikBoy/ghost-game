"""Reserve cards in the primary worktree so parallel worktrees see one queue."""
import argparse
import datetime
import fcntl
import os
from pathlib import Path
import re
import subprocess
import tempfile


def git(*args: str) -> str:
    return subprocess.check_output(["git", *args], text=True).strip()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("task", help="P07, R01, DEMO-4")
    parser.add_argument("owner", help="Distinct agent name or chat and role")
    parser.add_argument("scope", help="What is being worked on")
    parser.add_argument("--status", choices=["В работе", "На проверке", "Заблокировано", "Завершено", "Свободно"], default="В работе")
    args = parser.parse_args()
    task = args.task.upper()
    if not re.fullmatch(r"[A-Z]+-?[0-9]+", task):
        parser.error("Use a task ID such as P07 or DEMO-4")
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
        lines = path.read_text().splitlines()
        index = next((i for i, line in enumerate(lines) if line.startswith(f"| {task} |")), len(lines))
        row = "| " + " | ".join(fields) + " |"
        if index < len(lines):
            old = [x.strip() for x in lines[index].split("|")]
            if old[4] != "Свободно" and old[2] != fields[1]:
                parser.error(f"Already assigned: {lines[index]}")
            lines[index] = row
        else:
            lines.append(row)
        with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as tmp:
            tmp.write("\n".join(lines) + "\n")
        os.replace(tmp.name, path)
        print(path, row, sep="\n")


if __name__ == "__main__":
    main()
