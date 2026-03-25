---
name: PlanBuild
description: Supervisor workflow for AI-driven engineering with architect, planner, builder, reviewer, and tester roles
version: 1.0.0
---

PlanBuild is a supervisor workflow where an architect extracts components from architecture docs, a planner groups them into story docs, builders implement and test them via ralph-loop (TDD) in isolated worktrees, and you review at each stage.

## File Locations

Architecture docs and planning artifacts live in the **additional working directories** from the environment section (typically an Obsidian vault). They are never in the main code repo.

Story docs live in the tracker as issue descriptions. The tracker is discovered by checking the repo root CLAUDE.md and available MCP tools (`mcp__linear__*`, `mcp__shortcut__*`, etc.).

The code repo contains application code only.

## Agent Roles

| Role | Operates in | Reads from | Writes to |
|------|------------|------------|-----------|
| Architect | Vault | Vault docs, code repo | Component list (in vault) |
| Planner | Vault | Component list, vault docs | Story docs (in vault + tracker) |
| Builder | Code repo worktree | Story doc (tracker), vault docs | Code + tests |
| Reviewer | Code repo | Story doc (tracker), vault docs | Review summary (conversation) |
| Tester | Code repo | Story doc (tracker), builder's code | Test files only |

## Commands

### Planning (run from any directory)
- `/architect` — extract components and dependencies from architecture docs
- `/planner` — generate story docs from a confirmed component list

### Execution (run from code repo)
- `/builder <slug>` — implement a story via ralph-loop in the current worktree
- `/reviewer <slug>` — review a diff against its story doc
- `/tester <slug>` — harden test coverage after builder completes

### Automation (run from code repo)
- `/start-story <slug>` — create branch, worktree, tmux session, and launch Claude Code
- `/finish-story <slug>` — kill tmux session, remove worktree, delete branch after merge

## Naming Convention

The story slug flows through the entire system:
- Tracker label: `<slug>`
- Branch: `story/<slug>`
- Worktree: `.claude/worktrees/<slug>`
- tmux session: `claude::<repo>::story/<slug>`

## Conventions

- One builder per worktree
- Story docs follow the standard 12-section template (see `references/Story.md`)
- Do not modify files outside the story doc's stated scope
- Builders must not write to the vault (read-only access)
- Builders write tests alongside implementation (TDD), not as a separate step
- Every command skill discovers its inputs (tracker, vault) as Step 1 before doing anything else

## References
- **`references/Story.md`** — 12-section story doc template
- **`references/Architecture-Template.md`** — architecture doc template
