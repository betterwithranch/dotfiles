---
description: Launch a builder for a story in a new worktree and tmux session
argument-hint: <slug>
allowed-tools: Bash
---

Launch a builder for the story with slug "$ARGUMENTS".

Run the start-story script from the PlanBuild skill:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/start-story.sh "$ARGUMENTS"
```

This creates:
- Branch: `$ARGUMENTS` (created by worktree hook)
- Worktree: managed by Claude's `--worktree` flag
- tmux session: `claude::<repo>::$ARGUMENTS`
- Claude Code session with vault access
- Automatically starts `/builder $ARGUMENTS` in the new session

After the script completes, tell the user the tmux attach command from the script output so they can connect to the builder session.
