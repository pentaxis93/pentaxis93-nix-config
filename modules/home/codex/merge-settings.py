#!/usr/bin/env python3
"""Restore declared Codex keys while preserving the operator's settings."""

from collections.abc import MutableMapping
import json
import os
from pathlib import Path
import stat
import sys
import tempfile

import tomlkit
from tomlkit.exceptions import ParseError


def merge(settings, declared):
    for key, value in declared.items():
        if isinstance(value, dict):
            if not isinstance(settings.get(key), MutableMapping):
                settings[key] = tomlkit.table()
            merge(settings[key], value)
        else:
            settings[key] = value


def main():
    declared_path, config_path = map(Path, sys.argv[1:])
    declared = json.loads(declared_path.read_text(encoding="utf-8"))
    try:
        content = config_path.read_bytes()
        mode = stat.S_IMODE(config_path.stat().st_mode)
    except FileNotFoundError:
        content = b""
        mode = 0o600
    try:
        settings = tomlkit.parse(content.decode("utf-8"))
    except (UnicodeDecodeError, ParseError):
        print(f"codex settings: {config_path} is not valid TOML; declared keys not set",
              file=sys.stderr)
        return
    merge(settings, declared)
    config_path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary_path = tempfile.mkstemp(dir=config_path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as temporary:
            temporary.write(tomlkit.dumps(settings))
            os.fchmod(temporary.fileno(), mode)
        os.replace(temporary_path, config_path)
    finally:
        Path(temporary_path).unlink(missing_ok=True)


if __name__ == "__main__":
    main()
