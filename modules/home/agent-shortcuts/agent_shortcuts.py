#!/usr/bin/env python3
"""Shared implementation for the cx and cl agent shortcuts."""

import os
import sys


HARNESSES = {
    "codex": ("cx", "sol", "medium", {
            "sol": "gpt-5.6-sol", "luna": "gpt-5.6-luna",
            "terra": "gpt-5.6-terra", "astra": "gpt-6-astra",
        }),
    "claude": ("cl", "opus", "medium",
               {"opus": "opus", "sonnet": "sonnet", "fable": "fable"}),
}
EFFORTS = {
    "low": "low", "l": "low", "medium": "medium", "m": "medium",
    "high": "high", "h": "high", "xhigh": "xhigh", "xh": "xhigh",
    "max": "max", "ultra": "ultra",
}


class ShortcutError(Exception):
    code = 2


class MissingNative(ShortcutError):
    code = 127


def _parse(harness, argv):
    try:
        separator = argv.index("--")
    except ValueError:
        launcher_args, native_args = argv, []
    else:
        launcher_args, native_args = argv[:separator], argv[separator + 1:]

    if len(launcher_args) > 2:
        raise ShortcutError("too many launcher arguments; use --help")
    for argument in launcher_args:
        if not argument:
            raise ShortcutError("model must be nonempty; use --help")
        if argument.startswith("-"):
            raise ShortcutError(f"unknown launcher option {argument!r}; use --help")

    _, model, effort, aliases = HARNESSES[harness]
    if len(launcher_args) == 1 and launcher_args[0] in EFFORTS:
        effort = EFFORTS[launcher_args[0]]
    elif launcher_args:
        model = launcher_args[0]
        if len(launcher_args) == 2:
            if launcher_args[1] not in EFFORTS:
                raise ShortcutError(f"unknown effort {launcher_args[1]!r}; use --help")
            effort = EFFORTS[launcher_args[1]]
    return aliases.get(model, model), effort, native_args


def _native_argv(harness, model, effort, native_args):
    if harness == "codex":
        controls = ["--model", model, "-c", f'model_reasoning_effort="{effort}"',
                    "--dangerously-bypass-approvals-and-sandbox"]
    else:
        controls = ["--model", model, "--effort", effort,
                    "--dangerously-skip-permissions"]
    return [harness, *controls, *native_args]


def _help(harness):
    shortcut, model, effort, aliases = HARNESSES[harness]
    print(f"Usage: {shortcut} [model] [effort] [-- native-arguments...]")
    print(f"Default: {model} at {effort} effort")
    print("Efforts: low/l, medium/m, high/h, xhigh/xh, max, ultra")
    alias_help = ", ".join(f"{key}={value}" for key, value in aliases.items())
    print(f"Model aliases: {alias_help}")
    print("Every launch enables the native permission and sandbox bypass.")
    print("Arguments after -- pass through unchanged.")


def main(harness, argv):
    if harness not in HARNESSES:
        raise ValueError(f"unknown harness: {harness}")
    launcher_args = argv[:argv.index("--")] if "--" in argv else argv
    if launcher_args in (["--help"], ["-h"]):
        _help(harness)
        return 0
    model, effort, native_args = _parse(harness, argv)
    try:
        os.execvp(harness, _native_argv(harness, model, effort, native_args))
    except (FileNotFoundError, PermissionError) as exc:
        raise MissingNative(f"native {harness} executable was not found or could not run") from exc
    except OSError as exc:
        message = f"native {harness} executable failed to start ({exc.strerror or exc})"
        raise MissingNative(message) from exc


def command_main(harness, argv):
    try:
        return main(harness, argv)
    except ShortcutError as exc:
        print(exc, file=sys.stderr)
        return exc.code
