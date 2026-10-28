import json
from pathlib import Path
import subprocess
import sys
import tempfile
import tomllib
import unittest


SCRIPT = Path(__file__).resolve().parent / "merge-settings.py"
DECLARED = {
    "check_for_update_on_startup": False,
    "tui": {"status_line": ["model-with-reasoning", "current-dir", "context-used"]},
}


class MergeSettingsTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.declared = self.root / "declared.json"
        self.declared.write_text(json.dumps(DECLARED))
        self.config = self.root / ".codex" / "config.toml"

    def existing(self, content):
        self.config.parent.mkdir()
        self.config.write_text(content)

    def merge(self):
        return subprocess.run(
            [sys.executable, str(SCRIPT), str(self.declared), str(self.config)],
            capture_output=True, text=True,
        )

    def read(self):
        return tomllib.loads(self.config.read_text())

    def test_absent_file_is_created_with_declared_keys(self):
        result = self.merge()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.read(), DECLARED)
        self.assertFalse(self.config.is_symlink())

    def test_operator_keys_survive(self):
        self.existing('model = "gpt-6.1-sol"\n[projects."/x"]\ntrust_level = "trusted"\n'
                      '[tui]\nnotifications = false\nstatus_line = ["old"]\n')
        result = self.merge()
        self.assertEqual(result.returncode, 0, result.stderr)
        settings = self.read()
        self.assertEqual(settings["model"], "gpt-6.1-sol")
        self.assertEqual(settings["projects"]["/x"]["trust_level"], "trusted")
        self.assertFalse(settings["tui"]["notifications"])
        self.assertEqual(settings["tui"]["status_line"], DECLARED["tui"]["status_line"])

    def test_declared_key_is_restored(self):
        self.existing('check_for_update_on_startup = true\n')
        result = self.merge()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIs(self.read()["check_for_update_on_startup"], False)

    def test_replace_keeps_existing_readers_and_file_mode(self):
        original = 'check_for_update_on_startup = true\n'
        self.existing(original)
        self.config.chmod(0o640)
        with self.config.open() as reader:
            result = self.merge()
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(reader.read(), original)
        self.assertIs(self.read()["check_for_update_on_startup"], False)
        self.assertEqual(self.config.stat().st_mode & 0o7777, 0o640)

    def test_comments_survive(self):
        self.existing('# Operator choices\nmodel = "gpt-6.1-sol" # selected model\n'
                      'check_for_update_on_startup = true # managed\n'
                      '[tui] # interface\nnotifications = false # quiet\n')
        result = self.merge()
        self.assertEqual(result.returncode, 0, result.stderr)
        content = self.config.read_text()
        for comment in ('# Operator choices', '# selected model', '# managed',
                        '# interface', '# quiet'):
            self.assertIn(comment, content)
        self.assertIs(self.read()["check_for_update_on_startup"], False)

    def test_invalid_toml_is_left_alone(self):
        self.existing('model = [not valid TOML\n')
        original = self.config.read_bytes()
        result = self.merge()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.config.read_bytes(), original)
        self.assertEqual(result.stderr,
                         f"codex settings: {self.config} is not valid TOML; declared keys not set\n")

    def test_non_utf8_file_is_left_alone(self):
        self.config.parent.mkdir()
        original = b'model = "\xff"\n'
        self.config.write_bytes(original)
        result = self.merge()
        self.assertEqual(self.config.read_bytes(), original)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stderr,
                         f"codex settings: {self.config} is not valid TOML; declared keys not set\n")

    def test_merge_is_idempotent(self):
        self.existing('# Keep this\nmodel = "gpt-6.1-sol"\n[tui]\nnotifications = false\n')
        first = self.merge()
        self.assertEqual(first.returncode, 0, first.stderr)
        once = self.config.read_bytes()
        second = self.merge()
        self.assertEqual(second.returncode, 0, second.stderr)
        self.assertEqual(self.config.read_bytes(), once)


if __name__ == "__main__":
    unittest.main()
