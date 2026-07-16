---
name: authoring-skills
description: Directives for authoring Claude Code skills, covering
  descriptions, directive budgets, ordering, structure, and frontmatter
  validity. Use when creating, editing, or reviewing any SKILL.md or
  frontmatter description, and when deciding whether to split or merge
  skills — even for seemingly minor edits.
---

# Authoring Skills

Directives for writing skills that are actually discovered and actually get
followed.

## The description drives discovery

- Say when the skill applies, not just what it does — the concrete contexts
  where it applies ("editing any spec file") in searchable key terms, and
  nothing beyond what, when, and those terms: every description token is
  always in context, so each must earn its place in discovery.
- Counter poor discovery in the description — convention skills lose to "I
  already know this," and "use even if you already know RSpec" outperforms a
  neutral topic summary.

## Budget directives, not lines

- Keep the body to about 10 bullets, each carrying exactly one directive
  plus a compact reason — a bullet that chains a second action (a semicolon,
  a second imperative verb) counts as two directives, while parenthetical
  carve-outs and navigation lines count as zero. The number is a
  conservative heuristic, not a measured cliff (calibration:
  `references/evidence.md`).
- Cut any directive the model would get right anyway — only the ones that
  correct its actual defaults earn their compliance cost ("write clear code"
  corrects nothing).

## Order by stakes

- Lead with the directive most often violated, not the one with the worst
  worst-case — ordering is cheap insurance against silent omission, and the
  effect is unmeasured at small scale (a testing skill leads with "let over
  instance variables", violated daily, not a rare catastrophic case).

## Progressive disclosure

- Keep long examples, edge cases, and longer reasons in `references/` —
  the body is a recurring per-turn cost, while reference files cost nothing
  until read.
- Anchor each nuanced directive with one short inline example ("editing any
  spec file", "no fixtures") — a concrete example teaches the boundary more
  reliably than added prose, and more than one or two degrades.

## Split by discovery context, not topic

- Split only when discovery contexts genuinely diverge (plain-Ruby work loads
  `rspec` but not `rails-testing`) — co-loading skills face identical
  directive density, and every extra skill spends always-in-context listing
  space.

## Voice

- Phrase judgment-dependent directives as the action to take ("write yours
  with FactoryBot") rather than the thing to avoid — negated directives
  are dropped more often than positive ones. (Fixed named prohibitions like
  "no fixtures" are fine as-is.)

Navigation (not counted as directives): when creating a new skill or editing
frontmatter, read `references/mechanics.md` (validity requirements,
housekeeping, authoring decisions, how to eval a skill). The body states
directives at working strength — calibration, dates, and counter-evidence
live in `references/evidence.md`, so read it before auditing, editing, or
leaning on a number here.
