---
description: Implement a story by executing its story doc via ralph-loop
argument-hint: [slug]
allowed-tools: Read, Edit, Write, Bash, Grep, Glob
---

Implement and test the story with slug "$ARGUMENTS" using TDD via ralph-loop. Follow these steps in order.

## Step 1: Locate inputs (do this BEFORE anything else)

1. **Discover the tracker** — Read the repo root CLAUDE.md for tracker mentions (Linear, Shortcut, etc.). Check available MCP tools for tracker servers (`mcp__linear__*`, `mcp__shortcut__*`, etc.). If unclear, ask the user.
2. **Fetch the story doc** — Search the tracker for an issue with label "$ARGUMENTS". Read its description — this is the story doc.
3. **Locate the vault** — Architecture docs live in the **additional working directories** from the environment section. Read the Architecture References section of the story doc and fetch those docs from the additional working directories.
4. **Read CLAUDE.md** — Get baseline validation commands and quality gates from the repo root CLAUDE.md.

Do NOT proceed to Step 2 until the story doc and referenced architecture docs are read.

## Step 2: Construct the ralph-loop prompt

From the story doc, extract:
- **Implementation Plan** — the ordered steps
- **Validation** — commands to run after each change
- **Stop Condition** — derives the `--completion-promise` text
- **If Stuck** — recovery instructions

Combine validation commands from the story doc with quality gate commands from CLAUDE.md.

## Step 3: Start the ralph-loop

```
/ralph-loop "Implement story $ARGUMENTS. Read the story doc from the tracker
using the slug label '$ARGUMENTS'.

Use TDD for each implementation step: write a failing test, implement until
it passes, then move to the next step. Match existing test patterns in the repo.

Follow the implementation plan in the story doc phase by phase.

After each change, run validation:
<list validation commands from story doc Validation section>
<include any relevant validation from repo CLAUDE.md>

Before declaring done, run quality gates on all changed files:
<list quality gate commands from repo CLAUDE.md>
Fix any issues the quality gates surface, then re-run validation.

Stop condition: <text from story doc Stop Condition section>.

If stuck: read the 'If Stuck' section of the story doc and follow
recovery instructions. If recovery fails, stop and surface the problem."
--max-iterations 30
--completion-promise '<derived from Stop Condition — a clear, verifiable assertion>'
```

## Guardrails

Do not: redesign architecture, modify files outside the story doc's scope, write to the vault (read-only), change other stories, skip validation, ship code without tests.

**TDD is the default.** Write a failing test first, implement until it passes, repeat. Tests are part of the deliverable, not an afterthought.
