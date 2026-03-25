---
description: Clean up after a story merges (tmux, worktree, branch)
argument-hint: <slug>
allowed-tools: Bash
---

Clean up the story with slug "$ARGUMENTS" after its PR has merged.

Run the finish-story script from the PlanBuild skill:

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/finish-story.sh "$ARGUMENTS"
```

This removes:
- tmux session: `claude::<repo>::$ARGUMENTS`
- Worktree: `.claude/worktrees/$ARGUMENTS`
- Branch: `$ARGUMENTS` (if fully merged)

Remind the user to close the story in the tracker and add completion metadata.
