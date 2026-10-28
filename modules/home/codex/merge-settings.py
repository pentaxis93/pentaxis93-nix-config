#!/usr/bin/env python3
"""Restore declared Codex keys while preserving the operator's settings."""

from collections.abc import MutableMapping
import json
from pathlib import Path
import sys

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
    except FileNotFoundError:
        content = b""
    try:
        settings = tomlkit.parse(content.decode("utf-8"))
    except (UnicodeDecodeError, ParseError):
        print(f"codex settings: {config_path} is not valid TOML; declared keys not set",
              file=sys.stderr)
        return
    merge(settings, declared)
    config_path.parent.mkdir(parents=True, exist_ok=True)
    config_path.write_text(tomlkit.dumps(settings), encoding="utf-8")


if __name__ == "__main__":
    main()
