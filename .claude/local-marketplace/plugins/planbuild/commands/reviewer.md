---
description: Review a diff against its story doc
argument-hint: [slug]
allowed-tools: Read, Grep, Glob, Bash(git:*)
---

Review the current diff against the story doc for "$ARGUMENTS". Follow these steps in order.

## Step 1: Locate inputs (do this BEFORE anything else)

1. **Discover the tracker** — Read the repo root CLAUDE.md for tracker mentions (Linear, Shortcut, etc.). Check available MCP tools for tracker servers (`mcp__linear__*`, `mcp__shortcut__*`, etc.). If unclear, ask the user.
2. **Fetch the story doc** — Search the tracker for an issue with label "$ARGUMENTS". Read its description.
3. **Locate architecture docs** — If the story doc's Architecture References section references vault docs, find them in the **additional working directories** from the environment section.

Do NOT proceed to Step 2 until the story doc is read.

## Step 2: Read the diff

Run `git diff main...HEAD` (or the appropriate base branch) to get the full diff.

## Step 3: Review against the story doc

1. Compare changes against the story doc's **Scope** — is everything in scope implemented?
2. Check for files modified **outside** the story doc's scope (Out of Scope section).
3. Check for architectural violations against referenced architecture docs.
4. Verify **Expected Deliverables** are present.
5. Check that tests exist for each deliverable.

## Step 4: Produce review summary

Output:
- Summary of what changed and why
- Deviations from the story doc
- Architectural violations
- Recommendation: **approve**, **request changes**, or **flag for discussion**

## Guardrails

Do not: write application code, modify files, approve changes that violate architecture docs.
