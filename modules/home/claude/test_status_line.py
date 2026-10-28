import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


STATUS_LINE = Path(__file__).resolve().parent / "statusline-command.sh"


def run(script, stdin, home, path=None):
    return subprocess.run(
        ["/bin/sh", script],
        input=stdin,
        capture_output=True,
        text=True,
        env={"PATH": path or os.environ["PATH"], "HOME": str(home)},
    )


def path_without_jq(directory):
    """A PATH holding only cat, which is all the scripts need once jq is absent."""
    directory.mkdir()
    (directory / "cat").symlink_to(shutil.which("cat"))
    return str(directory)


class StatusLineTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name) / "home"
        self.home.mkdir()
        self.repo = Path(self.tmp.name) / "repo"
        self.repo.mkdir()
        self.git("init", "-q", "-b", "feature")
        self.git("-c", "user.name=t", "-c", "user.email=t@example.invalid",
                 "commit", "-q", "--allow-empty", "-m", "first")

    def git(self, *args):
        # The fixture repository must not depend on the machine's git configuration.
        isolated = {**os.environ, "GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_SYSTEM": os.devnull}
        subprocess.run(["git", "-C", self.repo, *args], check=True, capture_output=True, env=isolated)

    def show(self, payload=None, directory=None, home=None):
        payload = {
            "model": {"display_name": "Sonnet 5.5"},
            "workspace": {"current_dir": str(directory or self.repo)},
            **(payload or {}),
        }
        result = run(STATUS_LINE, json.dumps(payload), home or self.home)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def test_the_model_its_effort_and_the_branch_are_shown(self):
        self.assertEqual(self.show({"effort": {"level": "high"}}), "Sonnet 5.5 (high) | feature\n")

    def test_a_model_without_effort_is_shown_alone(self):
        self.assertEqual(self.show(), "Sonnet 5.5 | feature\n")

    def test_outside_a_repository_only_the_model_and_effort_are_shown(self):
        outside = Path(self.tmp.name) / "outside"
        outside.mkdir()
        self.assertEqual(self.show({"effort": {"level": "max"}}, directory=outside), "Sonnet 5.5 (max)\n")

    def test_a_detached_head_shows_its_short_commit(self):
        self.git("checkout", "-q", "--detach")
        commit = subprocess.run(["git", "-C", self.repo, "rev-parse", "--short", "HEAD"],
                                check=True, capture_output=True, text=True).stdout.strip()
        self.assertEqual(self.show(), f"Sonnet 5.5 | {commit}\n")

    def test_context_use_sits_between_the_model_and_the_branch(self):
        context = {"used_percentage": 42.4, "current_usage": {
            "input_tokens": 4000, "cache_creation_input_tokens": 30000,
            "cache_read_input_tokens": 50000, "output_tokens": 9000}}
        self.assertEqual(self.show({"effort": {"level": "high"}, "context_window": context}),
                         "Sonnet 5.5 (high) | 42% (84k) | feature\n")

    def test_token_counts_are_compacted(self):
        def tokens(count):
            usage = {"input_tokens": count}
            return self.show({"context_window": {"used_percentage": 1, "current_usage": usage}})
        self.assertEqual(tokens(0), "Sonnet 5.5 | 1% (0) | feature\n")
        self.assertEqual(tokens(999), "Sonnet 5.5 | 1% (999) | feature\n")
        self.assertEqual(tokens(1500), "Sonnet 5.5 | 1% (2k) | feature\n")
        self.assertEqual(tokens(1000000), "Sonnet 5.5 | 1% (1M) | feature\n")
        self.assertEqual(tokens(1250000), "Sonnet 5.5 | 1% (1.2M) | feature\n")
        self.assertEqual(tokens(999499), "Sonnet 5.5 | 1% (999k) | feature\n")
        self.assertEqual(tokens(999500), "Sonnet 5.5 | 1% (1M) | feature\n")

    def test_context_before_the_first_call_and_after_compaction_is_left_out(self):
        for context in ({"used_percentage": None, "current_usage": None}, {"context_window_size": 200000}):
            with self.subTest(context=context):
                self.assertEqual(self.show({"context_window": context}), "Sonnet 5.5 | feature\n")

    def test_a_percentage_without_a_token_breakdown_stands_alone(self):
        self.assertEqual(self.show({"context_window": {"used_percentage": 7, "current_usage": None}}),
                         "Sonnet 5.5 | 7% | feature\n")

    def test_context_shows_outside_a_repository(self):
        outside = Path(self.tmp.name) / "outside"
        outside.mkdir()
        context = {"used_percentage": 10, "current_usage": {"input_tokens": 20000}}
        self.assertEqual(self.show({"context_window": context}, directory=outside), "Sonnet 5.5 | 10% (20k)\n")

    def test_an_unreadable_payload_still_prints_a_line(self):
        for stdin in ("", "not json\n"):
            with self.subTest(stdin=stdin):
                result = run(STATUS_LINE, stdin, self.home)
                self.assertEqual((result.returncode, result.stdout), (0, "Claude\n"), result.stderr)

    def test_a_missing_model_name_falls_back_to_the_model_id(self):
        self.assertEqual(self.show({"model": {"id": "claude-x"}}), "claude-x | feature\n")


if __name__ == "__main__":
    unittest.main()
