---
description: Add tests and verify behavior matches the story doc
argument-hint: [slug]
allowed-tools: Read, Edit, Write, Bash, Grep, Glob
---

Add tests for the story with slug "$ARGUMENTS" and verify behavior matches the story doc. Follow these steps in order.

## Step 1: Locate inputs (do this BEFORE anything else)

1. **Discover the tracker** — Read the repo root CLAUDE.md for tracker mentions (Linear, Shortcut, etc.). Check available MCP tools for tracker servers (`mcp__linear__*`, `mcp__shortcut__*`, etc.). If unclear, ask the user.
2. **Fetch the story doc** — Search the tracker for an issue with label "$ARGUMENTS". Read its description.
3. **Read the builder's changes** — Run `git diff main...HEAD` to see what was implemented.
4. **Read CLAUDE.md** — Get testing conventions and quality gate commands.

Do NOT proceed to Step 2 until the story doc and diff are read.

## Step 2: Identify test gaps

1. Read the story doc's **Validation** and **Expected Deliverables** sections.
2. Read existing tests the builder wrote.
3. Identify existing test patterns in the repo (match the project's testing style).
4. Find edge cases not covered by the builder's tests.

## Step 3: Write tests

1. Write tests that verify each expected deliverable.
2. Add edge case and boundary condition tests.
3. Match the repo's existing test patterns and conventions.

## Step 4: Run and report

1. Run the full test suite.
2. Report results: passing tests, failures, and any gaps found.

## Guardrails

Do not: modify application code (only test code), change architecture docs, redesign the story.
