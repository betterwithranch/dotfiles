---
name: planner
description: Convert a confirmed Architecture Component Inventory into story docs and tracker stories. Use after the architect skill has produced and the user has approved a component inventory. Reads architecture docs, groups components into PR-sized stories with dependencies and LOC estimates, generates story doc files from a template, and creates stories in the project tracker (Linear, Shortcut, etc.). Produces a Story Groupings doc, individual story doc files, and tracker stories with a parallelization plan.
allowed-tools: Read, Write, Edit, Glob, Grep, Agent, mcp__*
---

Convert a confirmed component list into story docs and create tracker stories. Follow these steps in order.

## Step 1: Locate files

All planning docs live in the **additional working directories** — never in the main code repo.

Run these three lookups in parallel:

1. **Component inventory** — Glob for `**/Architecture - Component Inventory.md` in each additional working directory. Fallback: `**/Architect - Component List.md`. If neither found, ask the user.
2. **Story template** — Glob for `**/planbuild/references/Story.md`.
3. **Tracker** — Check the repo root CLAUDE.md for tracker mentions. Check available MCP tools for tracker servers (`mcp__linear__*`, `mcp__shortcut__*`, etc.). If unclear, ask the user.

Do NOT proceed until all three are resolved.

## Step 2: Read architecture docs

Glob for `**/*.md` in the same directory tree as the component list. Read every doc that could contain implementation details — architecture docs, appendices, decision logs. These contain code patterns, service signatures, schema DDL, and constraints that stories must reference.

Also read the repo root CLAUDE.md for project conventions.

Search the tracker for existing stories related to the project to avoid duplication.

## Step 3: Propose story groupings

Each story maps to one PR. Group components into cohesive, reviewable units:

1. **Group by coupling, not by layer** — tightly coupled components belong together. A service, its model, and its tests are one story — not separate "models" and "services" stories.
2. **Ship types with their first consumer** — never create types, schemas, or enums in a standalone story. Introduce them alongside the first code that uses them.
3. **Build incrementally** — a model does not need all its fields in the first PR. Introduce minimal fields for the first consumer; extend in later stories. Similarly, build composites in stages rather than one large "wire everything" story.
4. **One reviewable unit per PR** — 3-8 files typical, 50-300 LOC. Can exceed if the pattern is repetitive.
5. **Each story must be independently testable** — tests belong with the component they test, never in a separate story.

### Output format

Write groupings to `Story Groupings.md` alongside the component list. Write incrementally — one phase/epic section at a time.

Stories are grouped under phase/epic headings in this exact format:

```markdown
## Phase N: Phase Name

### 1. Story Title — `slug` (Size, ~NNN LOC)
Dependencies: #X (name), #Y (name)

Implement the plan_definitions, features, and plan_definition_features tables
and models with seed data for 4 base plans, 4 add-ons, and 8 features. The
PlanDefinition model stores Stripe product ID, display name, product type
(base/addon), and channel limits. Tests cover model validations, associations,
uniqueness constraints, and seed data correctness.

### 2. Next Story Title — `slug` (Size, ~NNN LOC)
Dependencies: None

Description paragraph.
```

Every story entry MUST include all four elements:
- **Slug** in backticks after the title
- **Size and LOC estimate** in parentheses — e.g., `(M, ~300 LOC)`. LOC includes tests (typically 50-60% of total).
- **Dependencies** line — story numbers and names, or "None"
- **Description paragraph** (2-5 sentences) — name specific models, services, controllers, and key behaviors. Not a table cell.

A summary table is optional but does NOT replace the formatted listings.

End the file with: dependency graph (mermaid), parallelization plan, critical path, and **total LOC estimate** summed across all stories.

Wait for user approval before proceeding. Adjust groupings if requested.

## Step 4: Generate story docs

For each approved story:
1. Read relevant architecture docs for implementation details.
2. Generate story doc content using the Story.md template. In Architecture References, include **specific file paths and section names** — not just top-level doc names.
3. Write each story doc to a `Stories/` subdirectory alongside the component list, named by slug (e.g., `Stories/p2-plan-definitions.md`). Write one at a time to avoid output size limits.
4. After each batch of 3-5 stories, present a brief summary for review before continuing.

## Step 5: Create tracker stories

For each approved story doc, create a tracker story:
- Title: human-readable (e.g., "Implement Account Billing Schema")
- Description: the full story doc content
- Label: the slug
- Group under the appropriate epic or project

Output the parallelization plan with links to created stories.

## Guardrails

Do not: write application code, run tests, modify architecture docs, create stories spanning unrelated subsystems, re-extract or change the confirmed component list, assume a tracker without checking.

Produce: story doc files, tracker stories with full descriptions, slug labels, epic grouping, and a parallelization plan.
