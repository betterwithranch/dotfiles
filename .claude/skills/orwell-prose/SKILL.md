---
name: orwell-prose
description: Orwell's six rules for plain English — cut every cuttable word, no stale metaphor, no long word where a short one will do, active over passive, everyday English over jargon. Use when writing or revising any prose: docs, READMEs, commit messages, PR descriptions, release notes, Slack messages, emails, essays, error messages, user-facing copy. Use when asked to tighten, trim, shorten, edit, proofread, de-jargon, or clarify writing, and on your own drafts before showing them even when nobody asked. Use even if you already write well — it targets defaults fluency leaves in place, like "delve", "leverage", and "it is important to note".
---

# Orwell's Rules

The six rules from *Politics and the English Language* (1946), applied to any
English prose — your own drafts as much as text you are handed to edit,
including whatever you write around the edit.

The reader is skimming, and pays for every word with attention rather than
time. More detail does not get read more carefully — it gets read less, so a
word carrying nothing lowers the odds the reader reaches the words that do. That
reason settles any case the rules below do not name.

The bolded six run in order of how often they get broken, not Orwell's numbering.

- Draft, then cut, then send. These are editing rules: "if it is possible to cut
  a word out" assumes words already on the page. Aiming for concision on the
  first pass produces stilted prose instead, so write it, then delete from it.
  Nothing below happens without this pass.
- Cut above the sentence too, where the six rules do not reach. Delete the
  weakest sentence in each paragraph; if it still says what it said, that
  sentence was padding. Cut any line announcing what comes next. Use a header
  or a bold label only when the piece is long enough for a reader to navigate
  (roughly 200 words) or the items are genuinely parallel — three sentences is
  three sentences, not three titled sections. Say each fact once: if it lives in
  one section, it does not reappear in a summary, decision block, or notes
  section — a second statement is padding even when the wording differs. And the
  cut is not done at the first fix; run it until nothing more can go.
- **If it is possible to cut a word out, always cut it out.** "It is important
  to note that the job retries" is "the job retries". Verbosity is the default
  failure of generated prose, so this rule does more work than the other five
  combined.
- **Never use a metaphor, simile, or other figure of speech which you are used
  to seeing in print.** Replace it with the plain thing it stands for: "delve
  into", "navigate the landscape", "at its core", "unlock the power of", "a
  game changer". A phrase that arrived ready-made is one you reached for
  instead of thinking. `references/stock-phrases.md` lists the ones that recur.
- **Never use a long word where a short one will do.** Use over utilize, help
  over facilitate.
- **Never use the passive where you can use the active.** Rewrite "the branch
  was frozen by the job" as "the job froze the branch" — shorter, and it names
  who acted. Passive earns its place when the actor is genuinely unknown or
  beside the point ("the file was deleted at some point last week").
- **Never use a foreign phrase, a scientific word, or a jargon word if you can
  think of an everyday English equivalent.** Keep the technical term when it is
  the actual name of the thing — idempotent, mutex, a class name, an HTTP verb
  — because swapping it loses meaning, which rule six forbids.
- **Break any of these rules sooner than say anything outright barbarous.**
  This rule is what stops the other five producing clipped, robotic prose. Read
  the corrected sentence aloud; if it is uglier, colder, or harder to follow
  than what it replaced, keep the original and move on.
- Match every claim to what you actually know. "Verified", "every", "never" and
  "cannot" carry the weight of a sentence, so check each against the evidence.
  Keep every hedge that is true — cutting "usually" from "usually safe" makes
  the sentence wrong rather than tighter — and leave quoted material, code,
  identifiers, log lines, and proper names exactly as written, since editing
  those changes facts rather than style. Orwell's name for the gap between what
  prose asserts and what its writer knows is insincerity, "the great enemy of
  clear language".
- Return the revised prose by itself: no rule-by-rule notes, no summary of what
  changed, no preamble. The reader wants usable text, and commentary buries it.
  Explain a particular change when asked, not before — and when asked for
  recommendations instead of a rewrite, the recommendations are prose too: run
  the same pass over them, and never open by summarising what follows.

<examples>
<example>
Opening by summarising the findings that follow, then giving them.

Bad:
> The doc is clean on the usual failures — no stock metaphors, no stacked
> hedges. The violations are duplication, passives, and two padding lines.
>
> Three passages say the same thing twice. Line 68 repeats line 79.

Good:
> Three passages say the same thing twice. Line 68 repeats line 79.
</example>

<example>
Bold labels doing the work of headers, over paragraphs too short for either.

Bad:
> **Wording.** Six of the twenty-six items are wording — the factual slips and
> the undated baseline.
>
> **Design.** The other twenty are design problems. It's worth noting that
> these are the ones that change what you actually build.

Good:
> Six are wording — the factual slips, the undated baseline. The other twenty
> are design and change what you build.
</example>

<example>
An abstract noun standing where a thing belongs, describing something nobody built.

Bad:
> A check constraint prevents a subscription from holding both an account
> reference and its own identifier during that window.

Good:
> No such constraint exists yet, and as described it would fail on existing
> rows: PR 7 backfills the account onto every subscription while the old
> identifier survives until PR 8.
</example>
</examples>

Navigation (not a directive): `references/orwell-on-content.md` holds the
essay's document-level argument — the questions Orwell asks of every sentence,
his four categories of bad writing, and the insincerity passage. Read it before
reviewing a whole document, where the failures are overstated claims and
abstraction rather than wording.
