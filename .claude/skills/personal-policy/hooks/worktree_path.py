#!/usr/bin/env python3
"""
PreToolUse guard that keeps tool calls inside the active git worktree.

When CLAUDE_PROJECT_DIR points inside a worktree, any tool call that
references the parent repo path (but not the worktree path) is denied with
a corrected path, so work never lands in the wrong checkout. Path-bearing
tools (Read/Write/Edit/Glob/Grep) are checked by their path field; Bash and
Agent are checked by their command/prompt text.
"""

import json
import os
import subprocess
import sys

PATH_FIELDS = {
    "Read": "file_path",
    "Write": "file_path",
    "Edit": "file_path",
    "Glob": "path",
    "Grep": "path",
}
TEXT_FIELDS = {
    "Bash": "command",
    "Agent": "prompt",
}


def _detect_worktree(start_dir: str) -> tuple[str, str] | None:
    """Return (parent_repo, worktree) if start_dir is in a LINKED git worktree,
    else None. Detection is git-based so it holds wherever the worktree lives on
    disk: in a linked worktree --git-dir != --git-common-dir, and the parent repo
    root is dirname(--git-common-dir). Never raises — any git failure (missing
    binary, timeout, non-git dir, bare repo) returns None so this PreToolUse hook
    can never crash and block every tool call."""
    if not start_dir:
        return None
    try:
        result = subprocess.run(
            ["git", "-C", start_dir, "rev-parse", "--path-format=absolute",
             "--show-toplevel", "--git-dir", "--git-common-dir"],
            capture_output=True, text=True, timeout=5,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    if result.returncode != 0:
        return None
    lines = result.stdout.splitlines()
    if len(lines) != 3:
        return None
    toplevel, git_dir, git_common_dir = (line.rstrip("/") for line in lines)
    if not toplevel or git_dir == git_common_dir:
        return None
    parent_repo = os.path.dirname(git_common_dir)
    if not parent_repo:
        return None
    return parent_repo, toplevel


def _own_isolation_worktree(cwd: str, agent_id: str, parent_repo: str) -> str | None:
    """The worktree Claude Code created for this subagent (`isolation: "worktree"`),
    or None.

    CLAUDE_PROJECT_DIR stays the parent session's worktree inside a subagent, so
    the subagent's own worktree needs this separate allowance. It is granted only
    to a linked worktree of the same repo named `agent-<agent_id>`, so a `cd` into
    another branch's worktree never matches."""
    if not agent_id:
        return None
    paths = _detect_worktree(cwd)
    if not paths:
        return None
    repo, worktree = paths
    if repo != parent_repo or os.path.basename(worktree) != f"agent-{agent_id}":
        return None
    return worktree


def _violation_index(value: str, base: str, allowed: tuple[str, ...]) -> int:
    """Offset of the first place `value` mentions `base` as a filesystem path, or
    -1 if it never does.

    A mention is `base` exactly or as a parent directory (`base` + separator), but
    NOT a mere string prefix of a sibling path that happens to share the name
    (e.g. `base` + '-infra', a separate repo): the character after `base` must be a
    path boundary (separator, quote, space, end-of-string), never a name character.

    An occurrence that begins one of the `allowed` paths is skipped. A worktree
    nested inside its parent repo contains the parent path as a prefix, so its own
    references must not count as violations — but judged per occurrence, so naming
    the worktree once cannot excuse a separate reference to the parent. Every
    occurrence is scanned, so Bash/Agent command text is covered, not just a lone
    path field, and the returned offset points at the offending mention rather than
    the first textual one.
    """
    start = 0
    while (i := value.find(base, start)) != -1:
        matched = next((path for path in allowed if value.startswith(path, i)), None)
        if matched:
            start = i + len(matched)
            continue
        after = value[i + len(base):i + len(base) + 1]
        if after == "" or not (after.isalnum() or after in "-_."):
            return i
        start = i + len(base)
    return -1


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except json.JSONDecodeError:
        sys.exit(0)

    start_dir = os.environ.get("CLAUDE_PROJECT_DIR") or data.get("cwd", "")
    paths = _detect_worktree(start_dir)
    if not paths:
        sys.exit(0)
    parent_repo, worktree = paths

    tool_name = data.get("tool_name", "")
    tool_input = data.get("tool_input", {})

    if tool_name in PATH_FIELDS:
        value = os.path.expanduser(tool_input.get(PATH_FIELDS[tool_name], ""))
    elif tool_name in TEXT_FIELDS:
        value = tool_input.get(TEXT_FIELDS[tool_name], "")
    else:
        sys.exit(0)

    own = _own_isolation_worktree(data.get("cwd", ""), data.get("agent_id", ""), parent_repo)
    allowed = (worktree, own) if own else (worktree,)
    at = _violation_index(value, parent_repo, allowed) if value else -1
    if at != -1:
        corrected = value[:at] + worktree + value[at + len(parent_repo):]
        print(json.dumps({
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "deny",
                "permissionDecisionReason": (
                    f"You are in a worktree. Use the worktree path '{worktree}' "
                    f"instead of the main repo path '{parent_repo}' "
                    f"(e.g. '{corrected}'). Never reference the main repo in a "
                    f"worktree."
                ),
            }
        }))

    sys.exit(0)


if __name__ == "__main__":
    main()
