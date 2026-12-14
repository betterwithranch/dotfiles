---
name: authoring-skills
description: Covers SKILL.md files — descriptions, instructions, body length,
  structure, ordering, and split/merge decisions. Use when reviewing,
  trimming, writing, or editing a skill.
---

# Authoring Skills

Directives for writing skills that are actually discovered and actually get
followed.

## The description drives discovery

- Say when the skill applies, not just what it does — the concrete contexts
  where it applies ("editing any spec file") in searchable key terms, and
  nothing beyond what, when, and those terms: every description token is
  always in context, so each must earn its place in discovery (no pointers
  to other skills — "for X see other-skill" states neither, and the listing
  already shows every skill).
- Counter poor discovery in the description — convention skills lose to "I
  already know this," and "use even if you already know RSpec" outperforms a
  neutral topic summary.

## Budget directives, not lines

- Keep the body to about 10 bullets, each carrying exactly one directive
  plus a compact reason (the mechanism, not a list of the alternatives
  considered) — a bullet that chains a second action (a semicolon,
  a second imperative verb) counts as two directives, while parenthetical
  carve-outs and navigation lines count as zero. The number is a
  conservative heuristic, not a measured cliff (calibration:
  `references/evidence.md`).
- Cut any directive the model would get right anyway — only the ones that
  correct its actual defaults earn their compliance cost ("write clear code"
  corrects nothing).

## Guidance, not documentation

- Write the durable rule the reader applies, not the current implementation — the tell you have crossed into documentation is that a code change forces a skill edit, and a skill coupled to code both rots silently and misguides once the code moves. Name types and signatures only as brief anchors, and keep examples abstract enough to survive a refactor (show that `_create` delegates to a builder, not a transcript of the real factory's fields).
- Write the rule at the level of the mechanism that made the code wrong, not the incident with its names swapped — name the mechanism first ("`.where` on an association always queries"), then check the rule would fire in an unrelated model or layer; a trigger that restates the incident ("a viewer's subset of a list row's association") teaches one case and misses the rest. Renaming `Client` to `Thing` makes the example generic, not the rule.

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
- Make that example concrete but generic — minimal invented types that show
  the rule (a `Thing`/`ThingBuilder`), never a transcript of live repo code.
  Concrete and generic are not opposites: `_create` delegates to a builder is
  both. A repo-specific example fails twice: it *drifts* (every change to that
  code forces a skill edit — the coupling the previous section names), and it
  *blurs the rule* (the reader cannot separate the essential principle from
  incidental repo detail, so they over-fit to the one case instead of applying
  the rule to theirs).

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
