import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path


SOURCE_BIN = Path(__file__).resolve().parent
SOURCE_MODULE = SOURCE_BIN / "agent_shortcuts.py"


class AgentShortcutsTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="agent shortcuts ")
        self.root = Path(self.temp.name)
        self.prefix = self.root / "installed prefix with spaces"
        (self.prefix / "bin").mkdir(parents=True)
        module_dir = self.prefix / "lib" / "agent-shortcuts"
        module_dir.mkdir(parents=True)
        for name in ("cx", "cl"):
            shutil.copy2(SOURCE_BIN / name, self.prefix / "bin" / name)
        shutil.copy2(SOURCE_MODULE, module_dir / "agent_shortcuts.py")

        self.fake_bin = self.root / "fake-bin"
        self.fake_bin.mkdir()
        self.capture = self.root / "capture.jsonl"
        fake_native = self.fake_bin / "fake-native"
        fake_native.write_text(
            "#!/usr/bin/env python3\n"
            "import json, os, sys\n"
            "with open(os.environ['AGENT_CAPTURE'], 'a', encoding='utf-8') as stream:\n"
            "    stream.write(json.dumps(sys.argv[1:]) + '\\n')\n"
            "raise SystemExit(int(os.environ.get('AGENT_EXIT', '0')))\n",
            encoding="utf-8",
        )
        fake_native.chmod(0o755)
        for command in ("codex", "claude"):
            (self.fake_bin / command).symlink_to(fake_native)

        self.env = os.environ.copy()
        self.env.update(
            {
                "PATH": f"{self.fake_bin}{os.pathsep}{self.env['PATH']}",
                "AGENT_CAPTURE": str(self.capture),
            }
        )

    def tearDown(self):
        self.temp.cleanup()

    def run_shortcut(self, command, *args, env=None):
        return subprocess.run(
            [str(self.prefix / "bin" / command), *args],
            env=env or self.env,
            text=True,
            capture_output=True,
        )

    def captured(self):
        return [json.loads(line) for line in self.capture.read_text().splitlines()]

    def test_default_argv_for_both_harnesses(self):
        self.assertEqual(self.run_shortcut("cx").returncode, 0)
        self.assertEqual(
            self.captured()[-1],
            [
                "--model",
                "gpt-5.6-sol",
                "-c",
                'model_reasoning_effort="medium"',
                "--dangerously-bypass-approvals-and-sandbox",
            ],
        )

        self.assertEqual(self.run_shortcut("cl").returncode, 0)
        self.assertEqual(
            self.captured()[-1],
            [
                "--model",
                "opus",
                "--effort",
                "medium",
                "--dangerously-skip-permissions",
            ],
        )

    def test_model_effort_aliases_and_native_arguments(self):
        for command, alias, expected in (
            ("cx", "sol", "gpt-5.6-sol"),
            ("cx", "luna", "gpt-5.6-luna"),
            ("cx", "terra", "gpt-5.6-terra"),
            ("cx", "astra", "gpt-6-astra"),
            ("cl", "opus", "opus"),
            ("cl", "sonnet", "sonnet"),
            ("cl", "fable", "fable"),
        ):
            self.assertEqual(self.run_shortcut(command, alias).returncode, 0)
            self.assertEqual(self.captured()[-1][1], expected)

        result = self.run_shortcut(
            "cx", "luna", "xh", "--", "--model", "native-model", "", "--"
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            self.captured()[-1],
            [
                "--model",
                "gpt-5.6-luna",
                "-c",
                'model_reasoning_effort="xhigh"',
                "--dangerously-bypass-approvals-and-sandbox",
                "--model",
                "native-model",
                "",
                "--",
            ],
        )

        result = self.run_shortcut("cl", "vendor-model", "h", "--", "--continue")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(
            self.captured()[-1],
            [
                "--model",
                "vendor-model",
                "--effort",
                "high",
                "--dangerously-skip-permissions",
                "--continue",
            ],
        )

    def test_effort_spellings_and_defaults_model_token(self):
        for spelling, expected in (
            ("low", "low"), ("l", "low"),
            ("medium", "medium"), ("m", "medium"),
            ("high", "high"), ("h", "high"),
            ("xhigh", "xhigh"), ("xh", "xhigh"),
            ("max", "max"), ("ultra", "ultra"),
        ):
            self.assertEqual(self.run_shortcut("cx", spelling).returncode, 0)
            self.assertEqual(
                self.captured()[-1][3], f'model_reasoning_effort="{expected}"'
            )

        self.assertEqual(self.run_shortcut("cx", "defaults").returncode, 0)
        self.assertEqual(
            self.captured()[-1][1:4],
            ["defaults", "-c", 'model_reasoning_effort="medium"'],
        )

    def test_help_and_parse_errors_do_not_launch(self):
        for command in ("cx", "cl"):
            result = self.run_shortcut(command, "--help")
            self.assertEqual(result.returncode, 0)
            self.assertIn("Usage:", result.stdout)
            self.assertNotIn("config", result.stdout.lower())
        self.assertFalse(self.capture.exists())

        for args in (("one", "two", "three"), ("--unknown",), ("model", "bad"), ("",)):
            result = self.run_shortcut("cx", *args)
            self.assertEqual(result.returncode, 2, args)
            self.assertIn("--help", result.stderr)
        self.assertFalse(self.capture.exists())

    def test_native_status_and_missing_executable_are_preserved(self):
        env = self.env.copy()
        env["AGENT_EXIT"] = "23"
        self.assertEqual(self.run_shortcut("cl", env=env).returncode, 23)

        empty_path = self.root / "empty-path"
        empty_path.mkdir()
        env["PATH"] = f"{empty_path}{os.pathsep}{os.defpath}"
        result = self.run_shortcut("cx", env=env)
        self.assertEqual(result.returncode, 127)
        self.assertIn("codex", result.stderr)


if __name__ == "__main__":
    unittest.main()
