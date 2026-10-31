import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parent / "merge-hooks.py"
BD = "/nix/store/example-beads/bin/bd"
# Orca's own Codex hook, as Orca writes it into ~/.codex/hooks.json.
ORCA = ("if [ -f '/home/u/.orca/agent-hooks/codex-hook.sh' ]; then /bin/sh "
        "'/home/u/.orca/agent-hooks/codex-hook.sh'; fi")
EVENTS = {"SessionStart": "startup|resume|clear", "UserPromptSubmit": None,
          "PreCompact": "manual|auto", "PostCompact": "manual|auto"}


class MergeHooksTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.hooks = Path(self.temp.name) / ".codex" / "hooks.json"

    def merge(self):
        return subprocess.run([sys.executable, str(SCRIPT), BD, str(self.hooks)],
                              capture_output=True, text=True)

    def read(self):
        return json.loads(self.hooks.read_text())["hooks"]

    def test_absent_file_gains_one_bd_codex_hook_per_event(self):
        self.assertEqual(self.merge().returncode, 0)
        hooks = self.read()
        self.assertEqual(set(hooks), set(EVENTS))
        for event, matcher in EVENTS.items():
            (group,) = hooks[event]
            self.assertEqual(group.get("matcher"), matcher)
            self.assertEqual(group["hooks"][0]["command"], f"{BD} codex-hook {event}")

    def test_other_entries_are_kept_and_stale_beads_entries_replaced(self):
        orca = {"hooks": [{"type": "command", "command": ORCA, "timeout": 10}]}
        stale = {"hooks": [{"type": "command", "command": "/old/bd codex-hook SessionStart"}]}
        self.hooks.parent.mkdir()
        self.hooks.write_text(json.dumps({"hooks": {"SessionStart": [orca, stale],
                                                    "UserPromptSubmit": [orca], "Stop": [orca]}}))
        self.assertEqual(self.merge().returncode, 0)
        hooks = self.read()
        self.assertEqual(hooks["SessionStart"][0], orca)
        self.assertEqual(len(hooks["SessionStart"]), 2)
        self.assertEqual(hooks["SessionStart"][1]["hooks"][0]["command"], f"{BD} codex-hook SessionStart")
        self.assertEqual(hooks["UserPromptSubmit"][0], orca)
        self.assertEqual(hooks["Stop"], [orca])

    def test_only_beads_hooks_leave_a_shared_group(self):
        other = {"type": "command", "command": "other-hook"}
        stale = {"type": "command", "command": "/old/bd codex-hook SessionStart"}
        self.hooks.parent.mkdir()
        self.hooks.write_text(json.dumps({"hooks": {"SessionStart": [{"hooks": [other, stale]}]}}))
        self.assertEqual(self.merge().returncode, 0)
        self.assertEqual(self.read()["SessionStart"][0], {"hooks": [other]})

    def test_an_unexpected_shape_is_left_alone_and_reported(self):
        for document in ({"hooks": []}, {"hooks": {"SessionStart": {}}},
                         {"hooks": {"SessionStart": ["text"]}}):
            with self.subTest(document=document):
                self.hooks.parent.mkdir(exist_ok=True)
                self.hooks.write_text(json.dumps(document))
                result = self.merge()
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(json.loads(self.hooks.read_text()), document)
                self.assertIn("unexpected", result.stderr)

    def test_a_second_merge_changes_nothing(self):
        self.merge()
        once = self.hooks.read_text()
        self.merge()
        self.assertEqual(self.hooks.read_text(), once)

    def test_invalid_json_is_left_alone_and_reported(self):
        self.hooks.parent.mkdir()
        self.hooks.write_text("{not json")
        result = self.merge()
        self.assertEqual(result.returncode, 0)
        self.assertEqual(self.hooks.read_text(), "{not json")
        self.assertIn("not valid JSON", result.stderr)


if __name__ == "__main__":
    unittest.main()
