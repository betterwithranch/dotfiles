# Evidence

Provenance for the claims in SKILL.md. For auditing or editing the skill —
not needed to apply it.

Contents: Evidence-decay policy · Compliance degrades with directive count ·
Primacy bias · Negation / positive framing · Examples vs abstract prose ·
Guidance not documentation · Description content · Loaded content is a
recurring cost · Skill-listing metadata budget · Poor discovery ·
Downweighted / dated

## Evidence-decay policy

LLM behavioral findings decay fast. Every claim below carries its source
date — living documentation, which has no publication date, carries its
retrieval date instead. Re-verify any finding older than ~12 months before
relying on it; when sources conflict, prefer newer and same-domain
(instruction-list results over document-QA results for skill-authoring
questions).

## Compliance degrades with directive count

- ManyIFEval / "Curse of Instructions" (Harada et al., ICLR 2025 submission,
  https://openreview.net/forum?id=R6q67CDBCH): with 1→10 simple verifiable
  instructions, the all-instructions-satisfied rate falls steeply. Note: 10
  is the benchmark's ceiling, not a threshold — decline is continuous from
  n=1.
- The "compliance ≈ per-directive^n" framing is a modeling assumption
  (independent failures), partly an artifact of the conjunctive
  all-instructions-satisfied metric — a useful mental model, not a
  discovered law.
- IFScale (Jaroslawicz et al. 2025, https://arxiv.org/abs/2507.11538): 20
  models; per-instruction accuracy ~99–100% at 50 directives, ~95% at 100,
  collapsing by 500 (best model: 68%). Errors dominated by omission, not
  modification.
- Counterweight (2026): replications (Arize,
  https://arize.com/blog/llm-instruction-following-benchmark-2026; Scorable)
  report frontier models tracking 2,000–5,000 simultaneous simple named
  constraints. This is why the ~10 budget is framed as a conservative
  heuristic, not a measured cliff — and why it still stands: skill directives
  are nuanced and behavioral, harder than keyword inclusion, and the budget
  also serves token cost and auditability.

## Primacy bias

- IFScale (2025): primacy-effect ratio ~2x at 50–100 instructions; ~0 at 10
  (near-perfect compliance leaves no skew to measure) and shrinking toward
  ~1.1–1.2 at 500. The "order by stakes" directive extrapolates this down to
  small skills as cheap insurance — the effect is not measured at ~10
  directives.
  No recency bump found for instruction lists.
- Mazur position-bias benchmark (2026,
  https://github.com/lechmazur/position_bias): model-average first-shown pick
  rate 64.3%; median model flips its choice in 41.3% of order-swapped pairs.
  Judge-order domain, current frontier models — primacy persists in the
  newest generation.

## Negation / positive framing

- EMNLP 2025 Findings (Barreto & Jana, "This is not a Disimprovement",
  https://aclanthology.org/2025.findings-emnlp.761.pdf): negation reasoning
  remains a challenge for current LLMs. 2025 practitioner consensus concurs
  for negative instructions.
- Counterpoint (Arize 2026): simple named prohibitions ("don't use phrase W")
  are tracked reliably at scale — the Voice directive targets nuanced
  behavioral prohibitions, not lexical bans.

## Examples vs abstract prose

- Practitioner guidance (Google prompt-engineering whitepaper, 2025; Anthropic
  skill-creator "Examples pattern", 2025–26): concrete examples out-teach
  abstract prose for format- and convention-following — basis for the
  anchor-each-nuanced-directive-with-an-example directive.
- "The Few-shot Dilemma: Over-prompting" (arXiv 2509.13196, 2025): excess
  examples measurably degrade performance — basis for the one-or-two-per-
  directive limit.
- Anthropic best-practices pre-share checklist (retrieved July 2026):
  "Examples are concrete, not abstract" — supports the concreteness
  requirement only; the presence-of-an-example directive and the one-or-two
  ceiling rest on the two sources above.

## Guidance not documentation

- Design principle, not an LLM behavioral finding: a directive or example that
  reproduces implementation detail fails two ways — it *drifts* (must be
  re-edited whenever that detail changes: maintenance burden plus stale,
  misguiding content) and, for examples specifically, it *blurs the rule* (a
  repo-specific example mixes the essential principle with incidental detail,
  so the reader over-fits to the one case instead of generalizing). Follows
  from documentation-rot and DRY applied to skill content; the over-fit facet
  is the mirror of the concrete-examples-out-teach-abstract-prose finding
  under "Examples vs abstract prose" — a *generic* concrete example keeps the
  teaching value without the coupling. No external source. Retrieved
  reasoning, 2026.
- Rule level (observed failure, October 2026): turning a review correction
  into a skill rule produced a rule scoped to the incident ("the viewer's
  subset of a record's association, in a list") with types renamed to
  `Thing`. It passed the generic-example check while the rule itself stayed
  narrow; the general mechanism (`.where` on a loaded association queries
  again) covered it and every other case. Basis for the
  mechanism-not-incident directive. Single observation, no external source.

## Description content

- Anthropic skill best practices (retrieved July 2026): the description
  drives discovery among "potentially 100+ available Skills"; required
  content is what the skill does, when to use it ("specific
  triggers/contexts"), and "specific key terms" — the docs name no other
  element, and their pre-share checklist repeats only this triad.
- Claude Code skills docs (retrieved September 2026, via Context7
  /websites/code_claude): `description` is "What the skill does and when to
  use it. Claude uses this to decide when to apply the skill." A pointer to
  another skill ("for X see Y") fits neither half — basis for the
  no-cross-skill-pointers carve-out.
- Anthropic skill-creator guidance (2025–26): models overlook applicable
  skills; "pushy" descriptions enumerate broader contexts. Its discovery-eval
  loop (scripts/run_loop.py) is the empirical arbiter for description content.
- EasyTool (Yuan et al., NAACL 2025,
  https://aclanthology.org/2025.naacl-long.44): concise tool instructions
  "significantly reduce token consumption and improve the performance of
  tool utilization" — conciseness helps discovery, so trimming is
  evidence-favored, not merely cost-saving.
- DRAFT (arXiv 2410.08197, 2024–25): interaction-feedback refinement of tool
  documentation improves tool use — measurement over intuition.
- Trace-Free+ (arXiv 2602.20426, 2026): description quality causally drives
  selection accuracy at 150+ tool scale (+60.89% query-level success,
  StableToolBench).

## Loaded content is a recurring cost

- Claude Code docs (https://code.claude.com/docs/en/skills, retrieved July
  2026): "Content remains in context across turns, so brevity is essential."
- EasyTool (NAACL 2025): conciseness cuts tokens and improves tool-use
  performance simultaneously — lean-by-default is a performance choice, not
  only a cost choice.
- Anthropic skill best practices
  (https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices,
  retrieved July 2026): "once Claude loads it, every token competes with
  conversation history and other context"; keep SKILL.md under 500 lines;
  move detail to bundled files (progressive disclosure); keep references one
  level deep.
- Chroma "Context Rot" (2025, https://www.trychroma.com/research/context-rot):
  degradation with input length operates at thousands-of-tokens scale — wrong
  regime for skill-file sizing; background for lean-by-default only.

## Skill-listing metadata budget

- Claude Code docs (https://code.claude.com/docs/en/skills and /settings,
  retrieved July 2026): every skill's name+description loads into the system
  prompt against a budget of ~1% of the context window
  (`skillListingBudgetFraction`). Two
  distinct mechanisms: on budget overflow, least-used skills' descriptions
  are dropped to name-only; separately, each entry is capped (~1,536 chars)
  and trimmed. The docs' overall thrust prefers one skill with bundled
  reference files over many narrow skills; no one-skill-one-capability
  mandate exists.

## Poor discovery

- Anthropic's skill-creator guidance (2025–26): models overlook applicable
  skills; "pushy" descriptions naming concrete contexts counteract it.

## Downweighted / dated

- Liu et al. 2023 "Lost in the Middle"
  (https://arxiv.org/abs/2307.03172): U-shaped attention (primacy + recency)
  in document-QA. Downweighted: 2023 finding, different domain; IFScale 2025
  found no recency bump for instruction lists, and 2023-era "put instructions
  last" blog advice re-cited by newer aggregators is not independent
  evidence. Not a basis for a "first or last" directive.
- 2022–23 negation research (Jang et al., negated prompts): superseded by
  the 2025 sources above.
