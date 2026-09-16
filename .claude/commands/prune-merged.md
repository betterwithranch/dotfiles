Run `bash ~/.claude/scripts/prune-merged.sh`. It fetches with prune, deletes
branches provably merged into main (`git branch -d`), and checks every
remote-gone branch against GitHub with `gh`.

The script prints three sections:
- DELETED — already removed (provably in main).
- PROVEN — a merged PR exists on GitHub. Real proof. Show me the list.
- REVIEW — remote gone but no merged PR found; left untouched.

After showing the output: if I confirm, `git branch -D` the PROVEN branches.
Never delete the REVIEW branches — summarize why each is flagged.
