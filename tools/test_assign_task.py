"""Integration tests for the task registry, isolated from the real worktrees."""

from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import unittest


SCRIPT = Path(__file__).with_name("assign_task.py")
REGISTRY = Path("docs/product-decisions/tasks/OWNERS.md")
HEADER = (
    "| Задача | Исполнитель | Ветка | Состояние | Работа | Обновлено |\n"
    "| --- | --- | --- | --- | --- | --- |\n"
)
THREAD_ID = "1234abcd-0000-7000-8000-000000000000"
AUTO_OWNER = "Codex · разработчик 89f6e8994e4928c7d37f"


class AssignTaskTest(unittest.TestCase):
    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name) / "primary"
        self.other = Path(temp.name) / "linked"
        self.registry = self.root / REGISTRY
        self.registry.parent.mkdir(parents=True)
        self.registry.write_text(HEADER, encoding="utf-8")
        (self.root / "tools").mkdir()
        shutil.copyfile(SCRIPT, self.root / "tools" / SCRIPT.name)
        # Git hooks can export GIT_DIR and GIT_INDEX_FILE from the calling repo.
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        self.env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1",
                        CODEX_THREAD_ID=THREAD_ID)
        self.git("init", "-b", "main")
        self.git("add", ".")
        self.git("-c", "user.name=Test", "-c", "user.email=test@example.org",
                 "commit", "-m", "Create task registry")
        self.git("worktree", "add", "-b", "codex/linked", str(self.other))

    def git(self, *args: str) -> None:
        subprocess.run(["git", *args], cwd=self.root, env=self.env, check=True,
                       capture_output=True, text=True, timeout=15)

    def cli(self, worktree: Path, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run([sys.executable, "tools/assign_task.py", *args],
                              cwd=worktree, env=self.env, capture_output=True,
                              text=True, timeout=15)

    def assign(self, worktree: Path, *args: str) -> None:
        result = self.cli(worktree, *args)
        self.assertEqual(result.returncode, 0, result.stderr)

    def assert_row(self, *expected: str) -> None:
        contents = self.registry.read_text(encoding="utf-8")
        self.assertTrue(contents.startswith(HEADER), contents)
        rows = contents.removeprefix(HEADER).strip().splitlines()
        self.assertEqual(len(rows), 1, contents)
        fields = [cell.strip() for cell in rows[0].strip("|").split("|")]
        self.assertEqual(fields[:-1], list(expected))
        self.assertTrue(fields[-1], "Missing update time")
        self.assertEqual((self.other / REGISTRY).read_text(encoding="utf-8"), HEADER)

    def test_auto_owner_and_task_aliases_update_one_shared_row(self) -> None:
        self.assign(self.other, "P07", "описание")
        self.assert_row("P07", AUTO_OWNER, "codex/linked", "В работе", "описание")
        for alias, status in [("p7", "На проверке"), ("p07", "Заблокировано"),
                              ("P007", "В работе"), ("P-07", "Завершено")]:
            with self.subTest(alias=alias):
                self.assign(self.root, alias, "новое описание", "--status", status)
                self.assert_row("P07", AUTO_OWNER, "main", status, "новое описание")

    def test_chats_with_the_same_prefix_are_distinct(self) -> None:
        self.assign(self.other, "P07", "След на трубе")
        self.env["CODEX_THREAD_ID"] = "1234abcd-ffff-7555-8888-222222222222"
        result = self.cli(self.root, "P7", "Другое задание")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(AUTO_OWNER, result.stderr)
        self.assert_row("P07", AUTO_OWNER, "codex/linked", "В работе", "След на трубе")

    def test_missing_chat_requires_an_explicit_owner(self) -> None:
        del self.env["CODEX_THREAD_ID"]
        self.assertNotEqual(self.cli(self.root, "R2", "Тест").returncode, 0)
        self.assertEqual(self.registry.read_text(encoding="utf-8"), HEADER)
        self.assign(self.other, "R2", "Вера", "Тест")
        self.assert_row("R02", "Вера", "codex/linked", "В работе", "Тест")

    def test_explicit_owner_controls_handoff(self) -> None:
        self.assign(self.root, "DEMO-1", "Вера", "Кухня")
        self.assert_row("DEMO-1", "Вера", "main", "В работе", "Кухня")
        before = self.registry.read_bytes()
        for status in ["В работе", "Свободно"]:
            result = self.cli(self.other, "DEMO-1", "Нина", "Смена", "--status", status)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("Вера", result.stderr)
            self.assertEqual(self.registry.read_bytes(), before)
        self.assign(self.root, "DEMO-1", "Вера", "Передача", "--status", "Свободно")
        self.assign(self.other, "DEMO-1", "Нина", "Смена")
        self.assert_row("DEMO-1", "Нина", "codex/linked", "В работе", "Смена")

    def test_only_one_concurrent_claim_succeeds(self) -> None:
        start = threading.Barrier(2, timeout=10)

        def claim(worktree: Path, task: str, owner: str) -> subprocess.CompletedProcess[str]:
            start.wait()
            return self.cli(worktree, task, owner, "Проверка")

        with ThreadPoolExecutor(max_workers=2) as pool:
            first = pool.submit(claim, self.root, "P-07", "Вера")
            second = pool.submit(claim, self.other, "p7", "Нина")
            results = [first.result(), second.result()]
        winners = [i for i, result in enumerate(results) if result.returncode == 0]
        self.assertEqual(len(winners), 1, results)
        winner, branch = [("Вера", "main"), ("Нина", "codex/linked")][winners[0]]
        self.assertIn(winner, results[1 - winners[0]].stderr)
        self.assert_row("P07", winner, branch, "В работе", "Проверка")


if __name__ == "__main__":
    unittest.main()
