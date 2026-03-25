---
description: Extract components and dependencies from architecture docs
allowed-tools: Read, Write, Edit, Glob, Grep, Agent
---

Scan architecture documents and produce a structured component list with dependencies. A code repo is required — without one, the architecture cannot be diffed against current state. Follow these steps in order.

## Step 1: Locate the code repo and architecture docs (do this BEFORE anything else)

**Code repo.** Verify the primary working directory is a code repository (`.git`, `package.json`, `pyproject.toml`, or similar markers). If it is not, check `additionalDirectories` from the environment section for a code repository. If no code repo is found in either location, stop and tell the user: "The architect skill requires a code repository so I can compare the architecture against the current codebase. Please re-run with a code repo as the primary working directory or add one via additionalDirectories."

**Architecture docs.** Architecture docs live in the **additional working directories** — never in the code repo itself.

1. Glob for `**/Overview.md` or `**/*.md` in each additional working directory (excluding the code repo) to find the architecture overview doc.
2. If multiple project directories exist, ask the user which project to extract components for.
3. Read the overview doc. Identify every linked or referenced document.

Do NOT search the code repo for architecture docs. Do NOT proceed to Step 2 until both the code repo and overview doc are confirmed.

## Step 2: Read all architecture docs (source of truth)

Read each linked doc using the Read tool. For each doc, identify further links (appendices, sub-documents, referenced files). Continue recursively until every referenced doc has been read. Track which files you have read.

**Read every doc yourself.** Do not delegate doc reading to agents — agent summaries are lossy and miss details.

As you read, extract: data models, services, jobs, migrations, APIs, UI components, integrations, constraints, and decisions. Note cross-document dependencies.

## Step 3: Read secondary docs

If you discover gap analyses, readiness checklists, decision logs, or archived docs, read them. For each open item, **search the architecture docs** to check whether it has been resolved. The architecture docs are the source of truth — secondary docs may be stale.

## Step 4: Scan the codebase

Scan the existing code repo — models, schema, services, jobs, controllers, tests — to understand current state. You may use agents for this step.

If the architecture references something that doesn't exist in the codebase, note it as a delta (work to be done), not a gap in the architecture.

## Step 5: Discover the tracker and check existing stories

1. Read the repo root CLAUDE.md for tracker mentions (Linear, Shortcut, Jira, GitHub Issues).
2. Check available MCP tools for tracker-related servers (`mcp__linear__*`, `mcp__shortcut__*`, etc.).
3. If unclear, ask the user: "Which tracker should I use? I see these MCP tools: [list]."
4. Search the tracker for existing stories related to the project.

## Step 6: Diff and analyze

Diff current state against target architecture:
- **New**: components that don't exist yet
- **Changed**: components that exist but need modification
- **Removed**: components the new architecture replaces
- **Renamed**: components that map to existing code under a different name

Identify dependencies. Determine build order: technical dependencies first, then business priorities from the architecture docs.

## Step 7: Output the component list

Build the component list incrementally, one section at a time. **Do not compose the entire document in a single response** — large responses cause API failures.

Present each section for review before moving on:
1. Current state (what exists today)
2. New components (organized by phase/group)
3. Changed components
4. Dependency map
5. Recommended build order
6. Verified gap list — only items genuinely missing after cross-referencing all architecture docs

After all sections are approved, write the file incrementally. **This file will be large — writing it in a single tool call will cause API errors.** Break it into multiple write/edit calls:

- Write the file with the first section using the Write tool. Save it in the same directory as the overview doc, named `Architecture - Component Inventory.md`.
- Append each subsequent section using the Edit tool (one section per call).
- Verify the final file is complete by reading it back.

## Guardrails

Do not: write application code, run tests, modify architecture docs, generate story docs (that's the planner's job), report gaps without first confirming they are unaddressed in the architecture docs.

Produce: a structured component list (by type), dependency map, migration analysis (new/changed/removed/renamed), recommended build order, and verified gap list.
