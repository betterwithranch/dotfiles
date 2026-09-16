#!/usr/bin/env bash
# Clean up local branches whose work is already in main.
#
# Group 1 — reachable from main (git proves it): deleted with `git branch -d`.
# Group 2 — remote gone (squash/rebase-merged): each checked against GitHub.
#   A merged PR is real proof -> printed as PROVEN.
#   No merged PR found -> printed as REVIEW, never touched.
#
# This script never force-deletes. It prints the branch names; the caller
# decides whether to run `git branch -D` on the PROVEN list.

set -euo pipefail

git fetch --prune --quiet

current="$(git symbolic-ref --short HEAD)"

# Branches checked out in any worktree (git forbids deleting these).
worktree_branches="$(git worktree list --porcelain \
  | awk '/^branch /{sub("refs/heads/","",$2); print $2}')"

excluded() {
  local b="$1"
  [[ "$b" == "main" || "$b" == "$current" ]] && return 0
  grep -qxF "$b" <<<"$worktree_branches" && return 0
  return 1
}

# --- Group 1: provably merged --------------------------------------------
deleted=()
while read -r b; do
  [[ -z "$b" ]] && continue
  excluded "$b" && continue
  git branch -d "$b" >/dev/null
  deleted+=("$b")
done < <(git branch --merged main --format='%(refname:short)')

# --- Group 2: remote gone, confirm via GitHub ----------------------------
proven=()   # "branch #pr"
review=()   # "branch reason"
while read -r b track; do
  [[ "$track" == "[gone]" ]] || continue
  excluded "$b" && continue
  pr="$(gh pr list --head "$b" --state merged --json number --jq '.[0].number' 2>/dev/null || true)"
  if [[ -n "$pr" ]]; then
    proven+=("$b #$pr")
  else
    ahead="$(git rev-list --count origin/main.."$b" 2>/dev/null || echo '?')"
    review+=("$b ($ahead commits not in main, no merged PR found)")
  fi
done < <(git for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads/)

echo "DELETED (${#deleted[@]}): ${deleted[*]:-none}"
echo
echo "PROVEN — merged PR on GitHub (${#proven[@]}):"
printf '  %s\n' "${proven[@]:-none}"
echo
echo "REVIEW — no merged PR, left alone (${#review[@]}):"
printf '  %s\n' "${review[@]:-none}"
