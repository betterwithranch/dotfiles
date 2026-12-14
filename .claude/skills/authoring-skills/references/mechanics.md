# Mechanics

Read when creating a new skill or editing frontmatter. Validity requirements,
housekeeping, and authoring decisions that don't earn body directives.

## Frontmatter validity

- `name`: kebab-case, ≤64 chars, no reserved words ("claude", "anthropic").
  Gerund verb-object form for procedure skills ("processing-pdfs",
  "authoring-skills"); convention and reference skills idiomatically use a
  noun phrase ("rails-testing"). Keep the pattern consistent across the
  skill collection.
- `description`: ≤1024 chars, no angle brackets, third person for what the
  skill covers ("Covers X") — the conventional imperative when-clause
  ("Use when Y") is fine, and first person is not. The combined listing entry
  (name + description) is capped around 1,536 chars. Every element must map
  to what the skill does, when to use it, or a searchable key term; anything
  else (reasons, mistake lists, directives, pointers to other skills)
  requires discovery-eval evidence before adoption. A pointer to another
  skill belongs in the body, and only where the reader needs it. When near the cap, trim what-terms before discovery contexts.
- Allowed frontmatter keys: `name, description, license, allowed-tools,
  metadata, compatibility` (`compatibility` is rarely needed).
- Validator: the skill-creator plugin ships one —
  `python3 <skill-creator-dir>/scripts/quick_validate.py <skill-dir>`
  (requires PyYAML).

## Authoring decisions

- Per-task choices earn body directives; one-time setup the environment
  already enforces (test-harness config, global tooling) earns a pointer to
  where it is configured — restating it spends budget on behavior enforced
  elsewhere.
- A snippet of roughly five lines or fewer that makes a directive unambiguous
  may stay inline; anything longer goes to `references/` with a read cue.
  One or two examples per directive is the sweet spot — piling on more
  measurably degrades compliance (dates: evidence.md).
- Repeated deterministic procedures belong in `scripts/`, not prose.
- Keep references one level deep — nested references get partially read.
- Open each reference file with a one-line cue saying when to read it.
- `references/` pays off only once the body would otherwise blow its
  directive or line budget; below that, one self-contained SKILL.md is
  correct.
- Trailing passive review lists are the least-followed part of a skill, but
  an active checklist the model copies into its work and checks off is a
  different, effective pattern.
- Emphasis (MUST/ALWAYS) is legitimate for genuine hard constraints when the
  constraint's reason is stated; caps without a reason is noise.
- "The model would get this right anyway" is only confirmable via the eval
  loop below — when unsure, keep the directive and mark it as a post-eval cut
  candidate rather than dropping it on a hunch.

## Housekeeping

- Use exactly one term per concept across all of a skill's files — this is a
  requirement, not a preference: synonyms read as separate concepts and force
  every reader to re-derive that they are the same thing.
- Date time-sensitive claims and keep them in references (see evidence.md's
  evidence-decay policy) — the body carries none.
- After changing any directive, re-verify every file against the full
  directive set — a new directive applies retroactively to content written
  before it.
- Give reference files over ~100 lines a table of contents.
- Test the skill with the model tiers that will actually run it.

## Measuring a skill

To measure whether a skill is discovered and whether output complies, run the
skill-creator eval loop (plugin: example-skills:skill-creator) — discovery
evals for the description, with-skill vs. baseline runs for the body.
