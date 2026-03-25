#!/usr/bin/env bash
# Launch a builder for a story: creates tmux session and starts Claude Code with worktree.
# Usage: start-story.sh <slug>
# Called by the /start-story command or directly from terminal.
set -euo pipefail

STORY="${1:-}"

if [ -z "$STORY" ]; then
  echo "Usage: start-story.sh <slug>"
  exit 1
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
REPO=$(basename "$REPO_ROOT")
SESSION="claude::${REPO}::${STORY}"

# Check if tmux session already exists
if tmux has-session -t "$SESSION" 2>/dev/null; then
  echo "Error: tmux session '$SESSION' already exists"
  echo "Attach with: tmux attach -t '$SESSION'"
  exit 1
fi

echo "Starting story: $STORY"

# Read vault path from settings.local.json
SETTINGS="$REPO_ROOT/.claude/settings.local.json"
VAULT_FLAG=""
if [ -f "$SETTINGS" ]; then
  VAULT_ROOT=$(python3 -c "
import json, os
with open('$SETTINGS') as f:
    d = json.load(f)
dirs = d.get('permissions', {}).get('additionalDirectories', [])
if dirs:
    print(os.path.expanduser(dirs[0]))
" 2>/dev/null || true)
  if [ -n "${VAULT_ROOT:-}" ]; then
    VAULT_FLAG="--add-dir '${VAULT_ROOT}'"
  fi
fi

# Start tmux session in the repo root
tmux new-session -d -s "$SESSION" -c "$REPO_ROOT"

# Launch Claude Code with --worktree to trigger WorktreeCreate hooks
tmux send-keys -t "$SESSION" "claude --worktree ${STORY} ${VAULT_FLAG}" C-m

# Wait for Claude to initialize, then send the builder command
sleep 3
tmux send-keys -t "$SESSION" "/builder $STORY" C-m

echo ""
echo "Builder started:"
echo "  Session:   $SESSION"
echo "  Worktree:  $STORY (managed by Claude)"
echo ""
echo "To connect to the builder session, open a new terminal and run:"
echo ""
echo "  tmux attach -t '$SESSION'"
echo ""
echo "(Detach with Ctrl-b d to return to your terminal)"
