---
name: decisions
description: Records decisions for a work item - PO answers, QA agreements, the user's own calls and assumptions - in decisions.md with origin, verbatim quote and what each one revokes, then shows the impact on the spec, the plan and code already written. Also lists the decisions in force. Use when the user pastes a PO answer, says "the PO decided", "we agreed that", "change of plan", "forget what we decided about", or asks what was decided.
argument-hint: "[work item id] [\"text of the answer\" | --list]"
---

# devline: record decisions

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md` and
`${CLAUDE_PLUGIN_ROOT}/references/work-item-folder.md`.

`decisions.md` is **append-only** and is the second source of truth after the original spec. This skill
writes only to the work item folder.

## 1. Context

Resolve the work item. Read `decisions.md` (create it from
`${CLAUDE_PLUGIN_ROOT}/templates/work-item/decisions.md` if missing), `po-questions.md`, `analysis.md`,
`spec.md` and `plan.md` if they exist.

`--list`: show the **valid** decisions (id, title, origin, date, one line), then the revoked ones in one
line each (`D-02 revoked by D-05`). Stop.

## 2. Read what was decided

The input may be a pasted answer from the PO (e-mail, chat, meeting notes), a QA agreement, or the user
saying it. Split it into atomic decisions: one decision = one thing that is now true.

For each one:

- **Quote**: the exact words that decided it. Do not paraphrase into the quote.
- **Origin**: PO, QA, dev, the user, or `assumption pending PO (Q-xx)` when the team decides to go ahead
  without the answer.
- **What it answers**: match against open Q-xx (and DIV-xx). If the answer is partial or ambiguous, say
  so and keep the question open with what is still missing. Do not stretch an answer to cover a question
  it does not address.
- **What it revokes**: compare with valid decisions. If it contradicts one, it revokes it; if it only
  refines it, it does not. When unsure, ask.
- **Spec document**: does the PO's document need updating for this to be official? Say what.

Show the list of decisions you understood **before** writing, each with quote, origin, Q answered and D
revoked. Write after the user confirms (adjusting the list is not confirmation of the rest).

**The answer to a stop** of an active run (`/devline:implement`) is already confirmed: write it without
asking, with the user's words as the quote and "at a stop of the run (PR n)" after the origin, update `spec.md` and `plan.md` right away, keep the phase and
both approvals, and go back to the run.

## 3. Write

- Append D-xx entries (next free number; never reuse).
- Mark revoked entries: `revoked by D-xx (<date>)`. Never delete or rewrite their text.
- In `po-questions.md`: status `answered (<date>, → D-xx)` and the answer verbatim; or
  `assumed (→ D-xx)` for an assumption.

## 4. Impact

For each new decision, find what it changes:

- `analysis.md` / `spec.md`: RN, AC, MSG it alters. Update `spec.md` only if it is still a draft; if it
  was approved, list the changes and say the spec needs re-approval (not for the answer to a stop).
- `plan.md`: tasks to add, change or drop.
- **Code already written**: search the work item's branch (`git grep`, the diff against the base) for
  what implements the old behavior; list `path:line`. A revoked decision's code must be undone: say so
  explicitly. Do not edit code in this skill.
- Tests that assert the old behavior.

Present the impact as a table (item, change, where). If code or an approved plan is affected, the next
step is `/devline:spec-plan` (re-plan) and a new approval before `/devline:implement`. For the answer to a
stop, the next step is the run itself.

## 5. Record

`state.md`: history line (`decisions · D-07..D-09; revokes D-03`), phase back to `spec-plan` if blocking
questions were answered or the plan must change (never for the answer to a stop). Next steps with the
impact.
