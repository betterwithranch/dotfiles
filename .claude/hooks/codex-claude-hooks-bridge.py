#!/usr/bin/env python3
"""Run configured Claude hooks from Codex hook events.

The bridge is intentionally source-driven: Codex can call this one user-level
helper, and the helper reads the current repo's Claude settings to decide which
Claude hooks should run for the incoming event.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import Any


EVENT_ALIASES = {
    "pre-tool-use": "PreToolUse",
    "post-tool-use": "PostToolUse",
    "stop": "Stop",
    "session-start": "SessionStart",
    "session-end": "SessionEnd",
}

CODEX_TOOL_ALIASES = {
    "apply_patch": ("Edit", "Write"),
    "functions.apply_patch": ("Edit", "Write"),
    "functions.exec_command": ("Bash",),
    "functions.write_stdin": ("Bash",),
    "exec_command": ("Bash",),
    "write_stdin": ("Bash",),
    "web.run": ("WebFetch", "WebSearch"),
}


def read_payload() -> dict[str, Any]:
    raw = sys.stdin.read()
    if not raw.strip():
        return {}

    try:
        payload = json.loads(raw)
    except json.JSONDecodeError as error:
        print(f"codex-claude-hooks-bridge: invalid hook JSON: {error}", file=sys.stderr)
        sys.exit(1)

    if not isinstance(payload, dict):
        print("codex-claude-hooks-bridge: hook payload must be a JSON object", file=sys.stderr)
        sys.exit(1)

    return payload


def run_git(cwd: Path, *args: str) -> str:
    result = subprocess.run(
        ["git", "-C", str(cwd), *args],
        capture_output=True,
        text=True,
        timeout=30,
        check=False,
    )
    if result.returncode != 0:
        return ""
    return result.stdout.strip()


def git_root(candidate: Path) -> Path | None:
    root = run_git(candidate, "rev-parse", "--show-toplevel")
    if not root:
        return None
    return Path(root).resolve()


def root_candidates(payload: dict[str, Any]) -> list[Path]:
    candidates: list[Path] = []
    for key in ("CODEX_PROJECT_DIR", "CLAUDE_PROJECT_DIR", "CWD", "PWD"):
        value = os.environ.get(key)
        if value:
            candidates.append(Path(value))

    for key in ("cwd", "working_directory", "project_dir", "project_root"):
        value = payload.get(key)
        if isinstance(value, str) and value:
            candidates.append(Path(value))

    candidates.append(Path.cwd())
    return candidates


def discover_repo_root(payload: dict[str, Any]) -> Path | None:
    seen: set[Path] = set()
    for candidate in root_candidates(payload):
        try:
            resolved = candidate.expanduser().resolve()
        except OSError:
            continue
        if resolved in seen:
            continue
        seen.add(resolved)

        root = git_root(resolved)
        if root:
            return root

        if (resolved / ".claude").exists():
            return resolved

    return None


def load_json(path: Path) -> dict[str, Any]:
    if not path.is_file():
        return {}

    try:
        data = json.loads(path.read_text())
    except json.JSONDecodeError as error:
        print(f"codex-claude-hooks-bridge: could not parse {path}: {error}", file=sys.stderr)
        return {}

    if isinstance(data, dict):
        return data
    return {}


def settings_files(repo_root: Path) -> list[Path]:
    home = Path.home()
    paths = [
        home / ".claude" / "settings.json",
        repo_root / ".claude" / "settings.json",
        repo_root / ".claude" / "settings.local.json",
    ]
    unique: list[Path] = []
    seen: set[Path] = set()
    for path in paths:
        try:
            resolved = path.resolve()
        except OSError:
            resolved = path
        if resolved in seen:
            continue
        seen.add(resolved)
        unique.append(path)
    return unique


def configured_hooks(repo_root: Path, event_name: str) -> list[dict[str, Any]]:
    hooks: list[dict[str, Any]] = []
    for settings_file in settings_files(repo_root):
        event_hooks = load_json(settings_file).get("hooks", {}).get(event_name)
        if not isinstance(event_hooks, list):
            continue
        hooks.extend(hook for hook in event_hooks if isinstance(hook, dict))
    return hooks


def hook_env(repo_root: Path) -> dict[str, str]:
    env = os.environ.copy()
    env["CLAUDE_PROJECT_DIR"] = str(repo_root)
    env["CODEX_PROJECT_DIR"] = str(repo_root)
    env["CWD"] = str(repo_root)
    env["PWD"] = str(repo_root)

    for settings_file in settings_files(repo_root):
        configured_env = load_json(settings_file).get("env")
        if not isinstance(configured_env, dict):
            continue
        for key, value in configured_env.items():
            if isinstance(key, str) and isinstance(value, str):
                env[key] = value

    return env


def tool_name(payload: dict[str, Any]) -> str:
    for key in ("tool_name", "tool", "name"):
        value = payload.get(key)
        if isinstance(value, str) and value:
            return value

    tool = payload.get("tool")
    if isinstance(tool, dict):
        for key in ("name", "tool_name"):
            value = tool.get(key)
            if isinstance(value, str) and value:
                return value

    return ""


def candidate_tool_names(payload: dict[str, Any]) -> set[str]:
    name = tool_name(payload)
    names = {name} if name else set()
    names.update(CODEX_TOOL_ALIASES.get(name, ()))
    return names


def matcher_applies(matcher: Any, payload: dict[str, Any]) -> bool:
    if matcher is None:
        return True
    if not isinstance(matcher, str):
        return False

    matcher = matcher.strip()
    if matcher in {"", "*"}:
        return True

    names = candidate_tool_names(payload)
    if not names:
        return False

    parts = [part for part in matcher.split("|") if part]
    if len(parts) > 1:
        return any(matcher_applies(part, payload) for part in parts)

    for name in names:
        if matcher == name:
            return True
        try:
            if re.fullmatch(matcher, name):
                return True
        except re.error:
            continue

    return False


def path_values(value: Any) -> list[str]:
    if isinstance(value, str):
        return [value]
    if isinstance(value, list):
        values: list[str] = []
        for item in value:
            values.extend(path_values(item))
        return values
    if isinstance(value, dict):
        values: list[str] = []
        for key in ("file_path", "path", "filename"):
            values.extend(path_values(value.get(key)))
        return values
    return []


def changed_files(repo_root: Path) -> list[Path]:
    names: set[str] = set()
    for args in (
        ("diff", "--name-only", "--diff-filter=AMR"),
        ("diff", "--name-only", "--diff-filter=AMR", "--cached"),
        ("ls-files", "--others", "--exclude-standard"),
    ):
        output = run_git(repo_root, *args)
        for line in output.splitlines():
            if line.strip():
                names.add(line.strip())

    paths: list[Path] = []
    for name in sorted(names):
        path = (repo_root / name).resolve()
        if path.is_file():
            paths.append(path)
    return paths


def paths_from_payload(payload: dict[str, Any], repo_root: Path) -> list[Path]:
    tool_input = payload.get("tool_input")
    if not isinstance(tool_input, dict):
        tool_input = {}

    raw_paths: list[str] = []
    for key in ("file_path", "path", "filename", "files", "paths", "edits"):
        raw_paths.extend(path_values(tool_input.get(key)))

    paths: list[Path] = []
    for raw_path in raw_paths:
        path = Path(raw_path)
        if not path.is_absolute():
            path = repo_root / path
        try:
            resolved = path.resolve()
        except OSError:
            continue
        if resolved.is_file() and repo_root in (resolved, *resolved.parents):
            paths.append(resolved)

    return paths


def compatible_payload(
    payload: dict[str, Any],
    event_name: str,
    repo_root: Path,
    file_path: Path | None = None,
) -> dict[str, Any]:
    translated = dict(payload)
    translated["hook_event_name"] = event_name

    tool_input = translated.get("tool_input")
    if not isinstance(tool_input, dict):
        tool_input = {}
    else:
        tool_input = dict(tool_input)

    if "command" not in tool_input and isinstance(tool_input.get("cmd"), str):
        tool_input["command"] = tool_input["cmd"]

    if file_path is not None:
        tool_input["file_path"] = str(file_path)
    elif "file_path" not in tool_input:
        paths = paths_from_payload(payload, repo_root)
        if not paths and event_name == "PostToolUse":
            paths = changed_files(repo_root)
        if len(paths) == 1:
            tool_input["file_path"] = str(paths[0])

    translated["tool_input"] = tool_input

    if not translated.get("tool_name"):
        names = candidate_tool_names(payload)
        preferred = next((name for name in names if name in {"Bash", "Edit", "Write"}), None)
        if preferred:
            translated["tool_name"] = preferred
        elif names:
            translated["tool_name"] = sorted(names)[0]

    return translated


def edit_payloads_for_hook(
    payload: dict[str, Any],
    event_name: str,
    repo_root: Path,
) -> list[dict[str, Any]]:
    if event_name != "PostToolUse":
        return [compatible_payload(payload, event_name, repo_root)]

    if not candidate_tool_names(payload).intersection({"Edit", "Write"}):
        return [compatible_payload(payload, event_name, repo_root)]

    paths = paths_from_payload(payload, repo_root)
    if not paths:
        paths = changed_files(repo_root)

    if not paths:
        return [compatible_payload(payload, event_name, repo_root)]

    unique: list[Path] = []
    seen: set[Path] = set()
    for path in paths:
        if path in seen:
            continue
        seen.add(path)
        unique.append(path)

    return [compatible_payload(payload, event_name, repo_root, path) for path in unique]


def run_command_hook(
    command: str,
    payload: dict[str, Any],
    repo_root: Path,
    timeout: int | float | None,
) -> subprocess.CompletedProcess[str]:
    if os.environ.get("CODEX_CLAUDE_HOOKS_BRIDGE_DRY_RUN"):
        print(command)
        return subprocess.CompletedProcess(command, 0, "", "")

    return subprocess.run(
        command,
        input=json.dumps(payload),
        capture_output=True,
        cwd=repo_root,
        env=hook_env(repo_root),
        shell=True,
        text=True,
        timeout=timeout or 600,
        check=False,
    )


def print_hook_output(result: subprocess.CompletedProcess[str]) -> None:
    if result.stdout:
        print(result.stdout, end="")
    if result.stderr:
        print(result.stderr, end="", file=sys.stderr)


def run_matching_hooks(event_name: str, repo_root: Path, payload: dict[str, Any]) -> int:
    hooks = configured_hooks(repo_root, event_name)
    if not hooks:
        return 0

    translated_payload = compatible_payload(payload, event_name, repo_root)
    final_code = 0

    matching_payload = translated_payload
    if event_name == "SessionStart":
        matching_payload = {"tool_name": payload.get("source", "")}
    elif event_name == "SessionEnd":
        matching_payload = {"tool_name": payload.get("reason", "")}

    for hook_group in hooks:
        if not matcher_applies(hook_group.get("matcher"), matching_payload):
            continue

        commands = hook_group.get("hooks")
        if not isinstance(commands, list):
            continue

        for hook in commands:
            if not isinstance(hook, dict):
                continue
            if hook.get("type", "command") != "command":
                continue

            command = hook.get("command")
            if not isinstance(command, str) or not command:
                continue

            timeout = hook.get("timeout")
            if not isinstance(timeout, (int, float)):
                timeout = None

            for hook_payload in edit_payloads_for_hook(payload, event_name, repo_root):
                result = run_command_hook(command, hook_payload, repo_root, timeout)
                print_hook_output(result)
                if result.returncode == 2:
                    final_code = 2
                elif result.returncode != 0 and final_code == 0:
                    final_code = result.returncode

    return final_code


def main() -> int:
    if len(sys.argv) != 2 or sys.argv[1] not in EVENT_ALIASES:
        events = "|".join(EVENT_ALIASES)
        print(f"Usage: codex-claude-hooks-bridge.py {{{events}}}", file=sys.stderr)
        return 1

    event_name = EVENT_ALIASES[sys.argv[1]]
    payload = read_payload()
    repo_root = discover_repo_root(payload)
    if repo_root is None:
        return 0

    return run_matching_hooks(event_name, repo_root, payload)


if __name__ == "__main__":
    raise SystemExit(main())
