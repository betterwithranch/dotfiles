#!/usr/bin/env bash
# Clean up after a story merges: kills tmux session, removes worktree, deletes branch.
# Usage: finish-story.sh <slug>
# Called by the /finish-story command or directly from terminal.
set -euo pipefail

STORY="${1:-}"

if [ -z "$STORY" ]; then
  echo "Usage: finish-story.sh <slug>"
  exit 1
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
REPO=$(basename "$REPO_ROOT")
BRANCH="$STORY"
SESSION="claude::${REPO}::${STORY}"
WORKTREE="$REPO_ROOT/.claude/worktrees/$STORY"

echo "Finishing story: $STORY"

# Kill tmux session if it exists
if tmux has-session -t "$SESSION" 2>/dev/null; then
  tmux kill-session -t "$SESSION"
  echo "Killed tmux session: $SESSION"
fi

# Remove worktree
if [ -d "$WORKTREE" ]; then
  git worktree remove "$WORKTREE"
  echo "Removed worktree: $WORKTREE"
fi

# Delete branch if fully merged
if git branch --list "$BRANCH" | grep -q "$BRANCH"; then
  if git branch -d "$BRANCH" 2>/dev/null; then
    echo "Deleted branch: $BRANCH"
  else
    echo "Branch $BRANCH not fully merged — use 'git branch -D $BRANCH' to force delete"
  fi
fi

echo ""
echo "Story finished: $STORY"
echo ""
echo "Reminder: Close the story in the tracker and add completion metadata:"
echo "  Completed: $(date +%Y-%m-%d) | PR: #??? | Status: merged"
