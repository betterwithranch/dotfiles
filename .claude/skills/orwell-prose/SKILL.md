---
name: orwell-prose
description: Applies George Orwell's six rules for writing plain English (Politics and the English Language, 1946) — no stale metaphor, no long word where a short one will do, cut every cuttable word, active over passive, everyday English over jargon, and break any rule sooner than write something ugly. Use when writing or revising any prose — docs, READMEs, commit messages, PR descriptions, release notes, Slack messages, emails, essays, blog posts, error messages, user-facing copy. Use when asked to tighten, trim, shorten, edit, proofread, de-jargon, plain-English, or clarify writing, and apply it to your own drafts before showing them even when nobody asked for editing help. Use even if you already write well — it targets defaults fluency leaves in place, like "delve", "leverage", "it is important to note", and stacked hedges.
---

# Orwell's Rules

The six rules from *Politics and the English Language* (1946), applied to any
English prose — your own drafts as much as text you are handed to edit. The
bolded six run in order of how often they get broken, not Orwell's numbering.

- Draft, then cut, then send. These are editing rules: "if it is possible to cut
  a word out" assumes words already on the page. Aiming for concision on the
  first pass produces stilted prose instead, so write it, then delete from it.
  Nothing below happens without this pass.
- Match the shape to the length. Headers, bold labels, and one idea per
  paragraph pad a short answer while breaking none of the six rules — three
  sentences is three sentences, not three titled sections.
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
  over facilitate, before over prior to, about over approximately, buy over
  purchase.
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
- Keep every hedge that is true. Cutting "usually" from "usually safe" makes
  the sentence wrong rather than tighter — these rules trim words, never
  claims, and a rewrite that changes what the text asserts has failed.
- Leave quoted material, code, identifiers, log lines, error strings, and
  proper names exactly as written. Editing those changes facts, not style.
- Return the revised prose by itself: no rule-by-rule notes, no summary of what
  changed, no preamble. The reader wants usable text, and commentary buries it.
  Explain a particular change when asked, not before.
