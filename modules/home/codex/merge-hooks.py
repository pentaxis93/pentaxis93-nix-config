#!/usr/bin/env python3
"""Merge the planning store's Codex hooks into hooks.json, keeping every other entry.

The entries are the ones `bd setup codex --global` writes, running `bd codex-hook`
at each event. Codex runs a hook only once the operator has trusted it.
"""

import json
import os
from pathlib import Path
import re
import stat
import sys
import tempfile

EVENTS = (
    ("SessionStart", "startup|resume|clear", "Loading Beads context"),
    ("UserPromptSubmit", None, "Refreshing Beads context"),
    ("PreCompact", "manual|auto", "Checking Beads context"),
    ("PostCompact", "manual|auto", "Scheduling Beads context refresh"),
)


# bd's own hook commands, `<path>/bd codex-hook <Event>`; Orca's codex-hook.sh is not one.
OURS = re.compile(r'(^|/)bd"? codex-hook ')


def well_formed(hooks):
    return isinstance(hooks, dict) and all(
        isinstance(groups, list) and all(
            isinstance(group, dict) and isinstance(group.get("hooks", []), list)
            and all(isinstance(hook, dict) for hook in group.get("hooks", []))
            for group in groups)
        for groups in hooks.values())


def without_ours(groups):
    kept = []
    for group in groups:
        hooks = [hook for hook in group.get("hooks", [])
                 if not OURS.search(str(hook.get("command", "")))]
        if hooks:
            kept.append({**group, "hooks": hooks})
    return kept


def main():
    bd, hooks_path = sys.argv[1], Path(sys.argv[2])
    try:
        content = hooks_path.read_text(encoding="utf-8")
        mode = stat.S_IMODE(hooks_path.stat().st_mode)
    except FileNotFoundError:
        content, mode = "", 0o644
    try:
        document = json.loads(content) if content.strip() else {}
        if not isinstance(document, dict):
            raise ValueError
    except ValueError:
        print(f"codex hooks: {hooks_path} is not valid JSON; Beads hooks not set", file=sys.stderr)
        return
    hooks = document.setdefault("hooks", {})
    if not well_formed(hooks):
        print(f"codex hooks: {hooks_path} has an unexpected shape; Beads hooks not set",
              file=sys.stderr)
        return
    for event, matcher, status in EVENTS:
        entry = {"hooks": [{"command": f"{bd} codex-hook {event}", "statusMessage": status,
                            "type": "command"}]}
        if matcher:
            entry["matcher"] = matcher
        hooks[event] = without_ours(hooks.get(event, [])) + [entry]
    hooks_path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary_path = tempfile.mkstemp(dir=hooks_path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as temporary:
            json.dump(document, temporary, indent=2)
            temporary.write("\n")
            os.fchmod(temporary.fileno(), mode)
        os.replace(temporary_path, hooks_path)
    finally:
        Path(temporary_path).unlink(missing_ok=True)


if __name__ == "__main__":
    main()
