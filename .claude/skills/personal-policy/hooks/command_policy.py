#!/usr/bin/env python3
"""
PreToolUse policy for Bash commands.

One ordered pipeline of rules over the command string. Each rule either
passes (returns None) or returns a decision dict; the first decision wins.
Block rules run before the approve rule, so a read-only command that also
does something disallowed (e.g. `grep x > /tmp/out`) is blocked rather than
auto-approved.

Every rule targets the same underlying problem: a command that cannot match
a simple allowlist prefix forces a manual approval prompt, or is unsafe /
has a better dedicated tool. Rewrite as one simple command per Bash call.
"""

import json
import os
import re
import shlex
import sys

# --- cd ----------------------------------------------------------------
# Block all `cd` (start of command, after a chain operator, after a newline,
# or inside a subshell). Use absolute paths, path arguments, or `git -C <path>`
# instead.
# Matched against the command with quoted spans blanked, so prose containing
# "cd " inside a commit message or grep pattern is not read as a command. The
# target is then read back out of the ORIGINAL string at the same offset, which
# is why the blanking preserves length — a quoted target survives it.
CD_AT_COMMAND_POS = re.compile(r"(?:^|&&|\|\||;|\n|\()\s*cd(?=\s|$)")
CD_TARGET = re.compile(r"\s+(?:\"([^\"]+)\"|'([^']+)'|(\S+))")

# --- other directory changes ------------------------------------------
# `cd` is not the only way to change the working directory, and the others hide
# from a command-position scan: `Dir.chdir`/`os.chdir`/`FileUtils.cd` live inside
# a quoted `ruby -e`/`python -c` string, `env -C`/`env --chdir` and `pushd` run a
# command in another dir. Changing directories is the wrong approach regardless
# of mechanism — address files by path and run tooling through `task`, which is
# already rooted in the worktree. Scanned against the RAW command (quotes
# intact) so an interpreter one-liner can't conceal the call; gated on a
# non-read-only command so `grep "Dir.chdir"` (a search for the term) is fine.
CHDIR_OPERATION = re.compile(
    r"\bDir\.chdir\b|\bos\.chdir\b|\bFileUtils\.cd\b|\bpushd\b"
    r"|\benv\s+(?:-C\b|--chdir\b)"
)

# --- shell loops -------------------------------------------------------
# A loop keyword at a command position. Loops batch many invocations into one
# unmatchable command. Run one simple command per call, or pass multiple
# arguments to a tool that natively accepts them.
LOOP = re.compile(r"(?:^|\n|;|&&|\|\||\||\()\s*(for|while|until)\b")

# --- array assignment --------------------------------------------------
# `name=(...)` at a command position. Bash arrays are shell-only syntax that
# can never match an allowlist prefix and signal a batch/loop workflow. Pass
# multiple arguments to a tool directly instead.
ARRAY_ASSIGN = re.compile(r"(?:^|\n|;|&&|\|\||\|)\s*[A-Za-z_][A-Za-z0-9_]*\+?=\(")

# --- path-qualified git ------------------------------------------------
# `/usr/bin/git` at a command position. The rules that understand git —
# the read-only approver and the redundant `-C` guard — recognise the command
# only as a bare `git`, so a path-qualified spelling silently escapes both.
# Keeping one spelling is what makes those rules trustworthy.
ABSOLUTE_GIT = re.compile(r"(?:^|\n|;|&&|\|\||\||\()\s*(/\S*/git)(?=\s|$)")

# --- pipe --------------------------------------------------------------
# A single `|` (not the `||` OR operator). Pipes chain commands into one
# unmatchable invocation. Allowed only when every segment is a read-only
# command (handled by the read-only approver); otherwise blocked.
PIPE = re.compile(r"(?<!\|)\|(?!\|)")

# --- echo noise --------------------------------------------------------
ECHO_AT_COMMAND_POS = re.compile(r"(?:^|\n|;|&&|\|\||\()\s*(echo)\b")
SEQUENCE = re.compile(r"&&|\|\||;")
DECORATIVE_ECHO = re.compile(r"echo\s+['\"]?\s*(?:===|---|\*\*\*|###)")

# --- file redirect -----------------------------------------------------
# Block `>`/`>>` that write to a file. A redirect makes the command
# unmatchable against an allowlist prefix, so it always prompts. Allowed:
# fd duplication (`2>&1`, `>&2`), stdin pipes, heredocs (`<<EOF`), arrows
# (`->`, `=>`), and any `>` inside a quoted string (commit messages, grep
# patterns) — quoted spans are stripped before the check.
QUOTED_SPAN = re.compile(r"'[^']*'|\"[^\"]*\"")
REDIRECT_TO_FILE = re.compile(r"(?<![0-9&=-])>>?\s*(?![&\s])")

# --- find -exec / find | xargs -----------------------------------------
FIND_EXEC = re.compile(r"find\s.*-exec\s+\w+")
FIND_XARGS = re.compile(r"find\s.*\|\s*xargs\b")

# --- segment splitting -------------------------------------------------
# Split a command into its individual segments on any sequence/pipe
# operator. Used by the read-only approver so that EVERY chained command is
# validated, not just the first — otherwise `grep x; rm -rf y` would
# auto-approve on the strength of its leading read-only `grep`.
SEGMENT_SPLIT = re.compile(r"&&|\|\||;|\||\n")

# --- read-only auto-approve --------------------------------------------
READONLY_COMMANDS = {
    "find", "grep", "egrep", "fgrep", "rg",
    "ls", "cat", "head", "tail", "wc",
    "tree", "file", "stat", "sort", "uniq",
    "tr", "cut", "paste", "comm", "diff",
    "sed", "awk", "xargs",
}
READONLY_EXEC_TARGETS = {
    "grep", "egrep", "fgrep", "cat", "head", "tail",
    "file", "stat", "wc", "ls", "basename",
}

# `find` is in READONLY_COMMANDS because it normally just lists paths, but
# several of its primaries act on what they match: -delete removes files, the
# -exec/-ok family runs an arbitrary command per hit, and the -f* family writes
# results to a file. Any of these makes the invocation a write, so it must not
# be auto-approved on the strength of the leading `find`.
FIND_MUTATING_PRIMARIES = {
    "-delete", "-exec", "-execdir", "-ok", "-okdir",
    "-fls", "-fprint", "-fprint0", "-fprintf",
}

# xargs options that consume a following token as their argument. Used to skip
# past option arguments when locating the command xargs will actually run.
XARGS_SHORT_ARG_OPTS = {"-I", "-i", "-n", "-P", "-L", "-l", "-s", "-d", "-E", "-e", "-a"}
XARGS_LONG_ARG_OPTS = {
    "--replace", "--max-args", "--max-procs", "--max-lines", "--max-chars",
    "--delimiter", "--eof", "--arg-file", "--process-slot-var",
}

# --- read-only git auto-approve ----------------------------------------
# A safe `git` read often can't match a simple allowlist prefix (e.g. a
# `git -C <other-worktree> log` reads like a directory escape), so it forces a
# manual approval prompt. Auto-approve a single git invocation when its
# subcommand only reads.
GIT_READONLY_ALWAYS = {
    "status", "log", "show", "diff", "rev-parse", "blame", "describe",
    "merge-base", "rev-list", "ls-files", "ls-tree", "show-ref", "for-each-ref",
    "reflog", "cat-file", "symbolic-ref", "name-rev", "shortlog", "whatchanged",
}
# Dual-use subcommands: read-only in their listing form, mutating with a write
# flag below. `git branch -a` lists (approve); `git branch -D x` deletes (skip).
GIT_READONLY_LISTING = {"branch", "tag", "remote", "stash", "config"}
GIT_MUTATING_FLAGS = {
    "-d", "-D", "-m", "-M", "-f", "--delete", "--rename", "--move",
    "--set-upstream", "--set-upstream-to", "--unset", "--add", "--edit",
    "--create-reflog", "--force",
}
# Options that take a following token as their argument; skipped when locating
# the subcommand so `git -C <path> branch` resolves to `branch`.
GIT_GLOBAL_ARG_OPTS = {"-C", "-c", "--git-dir", "--work-tree", "--namespace"}


def _deny(reason: str) -> dict:
    return {
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
    }


def _ask(reason: str) -> dict:
    return {
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "ask",
            "permissionDecisionReason": reason,
        }
    }


def _allow() -> dict:
    return {
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "allow",
            "permissionDecisionReason": "Read-only command auto-approved.",
        }
    }


def _blank_quoted(command: str) -> str:
    """The command with every quoted span replaced by as many spaces.

    A rule that looks for something at a shell command position must not fire on
    the same text sitting inside a quoted argument — a commit message, a grep
    pattern. Blanking rather than deleting keeps all offsets intact, so a rule
    can find a match here and read the real text back out of the original.
    """
    return QUOTED_SPAN.sub(lambda m: " " * len(m.group()), command)


def check_cd(command: str) -> dict | None:
    blanked = _blank_quoted(command)
    match = CD_AT_COMMAND_POS.search(blanked)
    if not match:
        return None
    target_match = CD_TARGET.match(command, match.end())
    if not target_match:
        return None
    target = target_match.group(1) or target_match.group(2) or target_match.group(3)
    return _deny(
        f"'cd {target}' is not allowed. Use absolute paths or paths relative "
        f"to the working directory instead. Pass directory arguments directly "
        f"to the command (e.g. find <path>, grep -r <pattern> <path>)."
    )


def check_chdir_operation(command: str) -> dict | None:
    # Skip if every segment is a read-only command — a literal `grep "Dir.chdir"`
    # or `rg os.chdir` is a search for the term, not a directory change.
    if _all_segments_readonly(command):
        return None
    if not CHDIR_OPERATION.search(command):
        return None
    return _deny(
        "Do not change the working directory by any mechanism (Dir.chdir, "
        "os.chdir, FileUtils.cd, env -C/--chdir, pushd). The session is already "
        "rooted in the correct worktree; changing directories risks operating in "
        "the wrong checkout. Address files by path, and run subproject tooling "
        "through its task (e.g. `task sanctum-be:*`), which runs in the right dir "
        "without moving."
    )


def check_absolute_git(command: str) -> dict | None:
    match = ABSOLUTE_GIT.search(_blank_quoted(command))
    if not match:
        return None
    return _deny(
        f"Call git as `git`, not `{match.group(1)}`. The path-qualified spelling "
        f"escapes the rules that read the git subcommand — the read-only "
        f"auto-approve and the redundant `-C` guard — so it prompts for safe "
        f"reads and slips writes past checks. Spell out any options you need "
        f"(e.g. `git --git-dir=... --work-tree=...`) after a bare `git`."
    )


def check_loops(command: str) -> dict | None:
    if not LOOP.search(_blank_quoted(command)):
        return None
    return _deny(
        "Do not use `for`/`while`/`until` loops in Bash. They never match an "
        "allowlist prefix, so they force a manual approval prompt. Run one "
        "simple command per Bash call (make multiple parallel Bash tool calls "
        "if needed), or use a command that natively accepts multiple arguments "
        "(e.g. `task ... -- file_a.py file_b.py`)."
    )


def check_echo_noise(command: str) -> dict | None:
    # The decorative check reads the banner text, which blanking would erase, so
    # it runs against the original — anchored at an echo the blanked string
    # agrees is at a command position.
    blanked = _blank_quoted(command)
    if ECHO_AT_COMMAND_POS.search(blanked) and SEQUENCE.search(blanked):
        return _deny(
            "Do not chain `echo` with other commands (via &&, ||, or ;). The "
            "compound command cannot match an allowlist prefix and forces a "
            "manual approval prompt. Describe what you're doing in your normal "
            "text output, and run the real command on its own."
        )
    if any(DECORATIVE_ECHO.match(command, match.start(1))
           for match in ECHO_AT_COMMAND_POS.finditer(blanked)):
        return _deny(
            "Do not emit decorative `echo` headers (=== / --- / ### labels). "
            "Describe what you're doing in your normal text output instead of "
            "printing section banners from the shell."
        )
    return None


def check_redirect(command: str) -> dict | None:
    unquoted = QUOTED_SPAN.sub("", command)
    if not REDIRECT_TO_FILE.search(unquoted):
        return None
    return _deny(
        "Do not redirect output to a file with `>`/`>>`. The redirect makes the "
        "command unmatchable against an allowlist prefix, so it always prompts. "
        "Run the command on its own and read its output, use a dedicated tool, "
        "or `run_in_background` and read the task output for large results."
    )


def check_find_exec(command: str) -> dict | None:
    blanked = _blank_quoted(command)
    if FIND_EXEC.search(blanked):
        return _deny(
            "Do not use `find -exec`. Use grep -r for searching, the Read tool "
            "for reading files, or explicit commands for other operations."
        )
    if FIND_XARGS.search(blanked):
        return _deny(
            "Do not use `find | xargs`. Use grep -r for searching, the Read tool "
            "for reading files, or explicit commands for other operations."
        )
    return None


def check_xargs(command: str) -> dict | None:
    unquoted = _blank_quoted(command)
    for raw in re.split(r"\s*\|\s*", unquoted):
        segment = raw.strip()
        if _first_command(segment) == "xargs" and not _xargs_is_readonly(segment):
            return _deny(
                "Do not run `xargs` with a non-read-only command — it is a "
                "per-item exec loop that never matches an allowlist prefix, so it "
                "forces a manual approval prompt (and can fan out a mutating "
                "command over many inputs). Run one simple command per Bash call "
                "(make multiple parallel Bash tool calls if needed), or use a tool "
                "that natively accepts multiple arguments (e.g. `task ... -- "
                "file_a.py file_b.py`)."
            )
    return None


def _first_command(segment: str) -> str:
    for token in segment.split():
        if re.match(r"^[A-Z_]+=", token):
            continue
        return token
    return ""


def _find_is_readonly(segment: str) -> bool:
    return not any(token in FIND_MUTATING_PRIMARIES for token in segment.split())


def _xargs_target(segment: str) -> str | None:
    """The command xargs will run, or None if it defaults to echo.

    Skips xargs's own flags (and any token an option consumes) to find the
    first non-option token, which is the utility xargs invokes per batch.
    """
    tokens = segment.split()
    if not tokens or tokens[0] != "xargs":
        return None
    i = 1
    while i < len(tokens):
        token = tokens[i]
        if token.startswith("--"):
            name, sep, _ = token.partition("=")
            if not sep and name in XARGS_LONG_ARG_OPTS:
                i += 2
            else:
                i += 1
            continue
        if token.startswith("-") and len(token) >= 2:
            if token in XARGS_SHORT_ARG_OPTS:
                i += 2
            else:
                i += 1
            continue
        return token
    return None


def _xargs_is_readonly(segment: str) -> bool:
    target = _xargs_target(segment)
    if target is None:
        return True
    return target in READONLY_EXEC_TARGETS


def _all_segments_readonly(command: str) -> bool:
    # Blank quoted spans so operators inside quotes (e.g. `grep 'a;b|c'`) do
    # not split the command into bogus segments.
    blanked = _blank_quoted(command)
    saw_segment = False
    for raw in SEGMENT_SPLIT.split(blanked):
        segment = raw.strip()
        if not segment:
            continue
        saw_segment = True
        cmd = _first_command(segment)
        if cmd not in READONLY_COMMANDS:
            return False
        if cmd == "find" and not _find_is_readonly(segment):
            return False
        if cmd == "xargs" and not _xargs_is_readonly(segment):
            return False
    return saw_segment


def check_array_assign(command: str) -> dict | None:
    if not ARRAY_ASSIGN.search(_blank_quoted(command)):
        return None
    return _deny(
        "Do not use bash array assignments (`name=(...)`). Array syntax never "
        "matches an allowlist prefix, so it forces a manual approval prompt, and "
        "it usually signals a batch/loop workflow. Run one simple command per "
        "Bash call (make multiple parallel Bash tool calls if needed), or pass "
        "multiple arguments to a tool that accepts them (e.g. `task ... -- "
        "file_a.py file_b.py`)."
    )


def check_pipe(command: str) -> dict | None:
    # Ignore `|` inside quoted spans (e.g. `grep -E 'a|b'`); only real pipe
    # operators should be considered. Blanking quoted spans (rather than
    # deleting them) preserves segment offsets for the read-only check.
    unquoted = _blank_quoted(command)
    if not PIPE.search(unquoted):
        return None
    if _all_segments_readonly(unquoted):
        return None
    return _deny(
        "Do not pipe (`|`) unless every stage is a read-only command. A pipe "
        "through a non-read-only command cannot match an allowlist prefix, so it "
        "forces a manual approval prompt. Run the first command on its own and "
        "read its output, or use a dedicated tool (Grep/Read/Glob) instead of "
        "piping through the shell."
    )


def check_compound(command: str) -> dict | None:
    # Deny command-position `;`, `&&`, `||` chains unless every segment is a
    # read-only command. A compound command cannot match a simple allowlist
    # prefix, so it forces a manual approval prompt; chaining is for output
    # batching/convenience, not necessity. Blank quoted spans first so a `;` or
    # `&&` inside a commit message or grep pattern does not count as a separator.
    blanked = _blank_quoted(command)
    if not SEQUENCE.search(blanked):
        return None
    if _all_segments_readonly(blanked):
        return None
    return _deny(
        "Do not chain commands with `;`, `&&`, or `||` unless every segment is "
        "read-only. A compound command cannot match an allowlist prefix, so it "
        "forces a manual approval prompt. Run one simple command per Bash call "
        "(make multiple parallel Bash tool calls if the steps are independent), "
        "and describe sequencing in your text rather than chaining in the shell."
    )


def _git_subcommand(tokens: list[str]) -> str | None:
    """The git subcommand, skipping global options (and any token they consume),
    or None if tokens isn't a plain `git ...` invocation."""
    if not tokens or tokens[0] != "git":
        return None
    i = 1
    while i < len(tokens):
        token = tokens[i]
        if not token.startswith("-"):
            return token
        name = token.split("=", 1)[0]
        if name in GIT_GLOBAL_ARG_OPTS and "=" not in token:
            i += 2  # option consumes the next token (e.g. `-C <path>`)
        else:
            i += 1
    return None


def _git_is_readonly(tokens: list[str]) -> bool:
    subcommand = _git_subcommand(tokens)
    if subcommand is None:
        return False
    if subcommand in GIT_READONLY_ALWAYS:
        return True
    if subcommand not in GIT_READONLY_LISTING:
        return False
    if any(token in GIT_MUTATING_FLAGS for token in tokens):
        return False
    if subcommand == "stash":
        return _stash_is_readonly(tokens)
    return True


def check_git_readonly_approve(command: str) -> dict | None:
    # Only a single, simple git invocation. Anything compound (operators, pipes,
    # redirects, substitutions) falls through to the block/prompt rules so we
    # never approve on the strength of a leading read-only git.
    if re.search(r"[&;|\n><`$()]", command):
        return None
    try:
        tokens = shlex.split(command)
    except ValueError:
        return None
    return _allow() if _git_is_readonly(tokens) else None


def _stash_is_readonly(tokens: list[str]) -> bool:
    # Bare `git stash` pushes (mutating); only `list`/`show` read.
    action = next((t for t in tokens[tokens.index("stash") + 1:]
                   if not t.startswith("-")), None)
    return action in {"list", "show"}


def check_git_stash_write(command: str) -> dict | None:
    """Ask before any stash operation that moves work, but not before reading it.

    `push`, `pop`, `apply`, `drop` and `clear` all shift uncommitted changes
    between the working tree and the stash, where they are easy to lose track
    of. `list` and `show` only read, and are approved by the read-only rule
    before this one runs.
    """
    try:
        tokens = shlex.split(command)
    except ValueError:
        return None
    for invocation in _git_invocations(tokens):
        if _git_subcommand(invocation) != "stash":
            continue
        if _stash_is_readonly(invocation):
            continue
        return _ask(
            "`git stash` moves uncommitted work between the working tree and "
            "the stash, so it needs approval even in auto mode. `stash list` "
            "and `stash show` only read and are approved automatically."
        )
    return None


# --- git -C <cwd> (redundant) -------------------------------------------
# Tokens that end one command and start another, so a later `git` is a fresh
# invocation rather than an argument of the previous one.
COMMAND_SEPARATORS = {"&&", "||", ";", "|", "&"}


def check_git_redundant_c(command: str, cwd: str) -> dict | None:
    """Deny `-C <path>` on any git invocation when <path> is the working directory.

    Scans every token so `-C` is caught wherever it sits (after other global
    options, or in a later segment of a chain), not only immediately after
    `git`. Tracked per-invocation so a non-git `-C` (e.g. `grep -C 3`) is
    ignored.
    """
    if not cwd:
        return None
    try:
        tokens = shlex.split(command)
    except ValueError:
        return None
    resolved_cwd = os.path.realpath(cwd).rstrip("/")
    in_git = False
    i = 0
    while i < len(tokens):
        token = tokens[i]
        if token in COMMAND_SEPARATORS:
            in_git = False
        elif not in_git:
            in_git = token == "git"
        elif token == "-C" and i + 1 < len(tokens):
            target = os.path.realpath(os.path.expanduser(tokens[i + 1]))
            if target.rstrip("/") == resolved_cwd:
                return _deny(
                    f"Drop `-C {tokens[i + 1]}` — you are already in that "
                    f"directory. Use `git <subcommand>` directly."
                )
            i += 1
        i += 1
    return None


# --- git writing to a foreign repository --------------------------------
# Options that point git at a repository other than the one in the working
# directory. A write aimed there lands in a checkout nobody is looking at, so
# it needs a human even when the session is in auto mode. Read-only
# subcommands are exempt — those are the whole point of `git -C`.
GIT_LOCATION_OPTS = {"-C", "--git-dir", "--work-tree"}


def _git_invocations(tokens: list[str]) -> list[list[str]]:
    """Each `git ...` invocation in the command, split on command separators."""
    invocations = []
    current = None
    for token in tokens:
        if token in COMMAND_SEPARATORS:
            current = None
        elif current is not None:
            current.append(token)
        elif token == "git":
            current = [token]
            invocations.append(current)
    return invocations


def _foreign_location(tokens: list[str], resolved_cwd: str) -> str | None:
    """The first location option pointing outside cwd, as written, or None."""
    i = 1
    while i < len(tokens):
        name, _, inline = tokens[i].partition("=")
        if name in GIT_LOCATION_OPTS:
            if inline:
                value = inline
            elif i + 1 < len(tokens):
                value = tokens[i + 1]
                i += 1
            else:
                return None
            target = os.path.realpath(os.path.expanduser(value)).rstrip("/")
            if target != resolved_cwd and not target.startswith(resolved_cwd + "/"):
                return value
        i += 1
    return None


def check_git_foreign_write(command: str, cwd: str) -> dict | None:
    if not cwd:
        return None
    try:
        tokens = shlex.split(command)
    except ValueError:
        return None
    resolved_cwd = os.path.realpath(cwd).rstrip("/")
    for invocation in _git_invocations(tokens):
        location = _foreign_location(invocation, resolved_cwd)
        if location is None or _git_is_readonly(invocation):
            continue
        return _ask(
            f"`{_git_subcommand(invocation)}` writes to the repository at "
            f"{location}, not the working directory. A write to a checkout "
            f"nobody is watching needs approval even in auto mode. Read-only "
            f"subcommands there are approved automatically."
        )
    return None


def check_readonly_approve(command: str) -> dict | None:
    if _all_segments_readonly(command):
        return _allow()
    return None


def _commit_stages_all(invocation: list[str]) -> bool:
    """True if a `git commit` invocation also stages tracked changes (-a/--all).

    Catches the flag wherever it sits — `-a`, a short cluster like `-am`, or
    `--all` after the message — which a settings.json prefix rule cannot.
    """
    for token in invocation:
        if token == "--all":
            return True
        if token.startswith("-") and not token.startswith("--") and "a" in token[1:]:
            return True
    return False


def check_git_add_commit(command: str) -> dict | None:
    """Staging and commits are the user's call.

    `git add` asks — staging is normally the user's decision, but an approved
    add keeps unattended flows like a rebase workable. A commit that stages
    everything (`-a`/`--all`) hides what gets staged inside the commit, so it
    is denied. Every other `git commit` asks, so the user still approves each
    one but a commit is never blocked entirely.
    """
    try:
        tokens = shlex.split(command)
    except ValueError:
        return None
    for invocation in _git_invocations(tokens):
        subcommand = _git_subcommand(invocation)
        if subcommand == "add":
            return _ask(
                "`git add` needs the user's approval — staging is the user's "
                "decision. Prefer leaving changes unstaged for the user to stage "
                "themselves."
            )
        if subcommand == "commit":
            if _commit_stages_all(invocation):
                return _deny(
                    "`git commit -a`/`--all` stages tracked changes as part of the "
                    "commit, bypassing the user's control over staging. Drop the "
                    "flag; the user stages first, then you commit what they staged."
                )
            return _ask(
                "A commit needs the user's approval — the user decides when work "
                "is committed. Committing what the user has staged is fine on "
                "approval; staging on their behalf (git add, commit -a) is not."
            )
    return None


RULES = (
    check_cd,
    check_chdir_operation,
    check_absolute_git,
    check_loops,
    check_array_assign,
    check_echo_noise,
    check_redirect,
    check_find_exec,
    check_xargs,
    check_pipe,
    check_compound,
    check_git_add_commit,
    check_git_readonly_approve,
    check_readonly_approve,
)


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except json.JSONDecodeError:
        sys.exit(0)

    if data.get("tool_name") != "Bash":
        sys.exit(0)

    command = data.get("tool_input", {}).get("command", "")
    if not command:
        sys.exit(0)

    cwd = data.get("cwd", "")

    decision = check_git_redundant_c(command, cwd)
    if decision is not None:
        print(json.dumps(decision))
        sys.exit(0)

    for rule in RULES:
        decision = rule(command)
        if decision is not None:
            print(json.dumps(decision))
            sys.exit(0)

    decision = check_git_foreign_write(command, cwd) or check_git_stash_write(command)
    if decision is not None:
        print(json.dumps(decision))

    sys.exit(0)


if __name__ == "__main__":
    main()
