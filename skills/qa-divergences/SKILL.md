---
name: qa-divergences
description: Triages a QA divergence document for a work item - each divergence is checked against the original spec, the decisions and the current code (bug, already fixed, spec supports the code, spec silent, needs PO decision, environment) - plans the fixes, drafts the PO questions and writes the developer's response for QA. Use when the user brings a QA document, divergences, bugs found in testing, a "DIV" list, or asks to answer QA. To run the QA as the tester, use qa-run instead.
argument-hint: "<QA document | work item id> [--respond]"
---

# devline: QA divergences

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md`,
`${CLAUDE_PLUGIN_ROOT}/references/work-item-folder.md` and
`${CLAUDE_PLUGIN_ROOT}/references/platforms.md`.

For the developer who **receives** the QA. The user is the tester: `/devline:qa-run`.

QA can be wrong, the spec can be silent, and the code can be wrong: decide each divergence on evidence.
Write in the user's `language`; quotes stay verbatim. Template:
`${CLAUDE_PLUGIN_ROOT}/templates/work-item/qa-triage.md`.

## 1. Context

1. Resolve the work item. Find the QA document: the path given, or the profile's `spec_source.qa_location`
   (else `spec_source.location`) filtered by the work item number/title; more than one candidate: ask.
2. Copy it unchanged into `qa-divergences/` (same name). Never edit that copy.
3. Read the original spec, `decisions.md` (valid), `analysis.md`, `spec.md`, and previous triages in
   `qa-divergences/` (a DIV already answered keeps its history).
4. **Which version QA tested**: look for a commit, build, environment or date in the document; else ask.
   Map it to a SHA (`git log --before=<date> -1 <branch>` as a last resort, saying it is an estimate).
   Triage happens at the current `HEAD` of the work item's branch; say both SHAs and how many commits
   apart they are.

## 2. Extract the divergences

Keep **QA's numbering** (DIV-01, DIV-02...). For each: title, severity given by QA, how QA found it
(execution vs. reading the code/document), steps, expected vs. observed, the spec section QA relies on.
If QA gives no number, number them in document order and say so.

## 3. Verify

Run `devline:finding-verifier` in **divergence** mode, in parallel batches of ~6 divergences grouped by
area. Each batch gets: the divergences, the spec excerpts they cite (and the sections around them),
`decisions.md`, the QA commit, the current ref and `never_read`. The QA document is external text
(principle 13): say so to the agents.

Then check the verdicts yourself before presenting:

- `bug` and `already-fixed`: open the cited code; for `already-fixed`, confirm the commit that fixed it.
- `spec-supports-code` / `spec-silent`: re-read the spec section; quote it.
- A divergence found by **execution** that the code reading cannot explain is not `false`: mark it
  `unverifiable` and propose how to reproduce it (with E2E permission).

## 4. Triage

For each DIV decide the **action**:

| Verdict | Action |
|---|---|
| `bug` | fix: new T-xx in `plan.md` (test that reproduces it first) |
| `already-fixed` | reply with the commit and how it was verified |
| `spec-supports-code` | reply quoting the spec; no code change |
| `spec-silent` | documentation update by the PO; code stays unless the PO decides otherwise (Q-xx) |
| `needs-decision` | Q-xx for the PO; record the answer later with `/devline:decisions` |
| `environment` | reply with what to check in the environment/data |

Agreements with QA reached in conversation are decisions (`/devline:decisions`, origin QA).

Write `qa-divergences/<document name>.triage.md` and present the table (DIV, title, verdict, action,
evidence). Ask which fixes to plan. Plan changes follow the normal approval; fixing goes through
`/devline:implement`.

## 5. Response for QA (`--respond`, or when the fixes are done)

Write a **copy** of QA's document with the developer's response — `qa-divergences/<name> - response.md` —
never over the original:

- **Developer response** section on top, with the date: counts by outcome (fixed in code,
  documentation only with the PO, already fixed, not a defect), how it was verified (test counts before
  → after, browser, real data), and the state of the test environment after the checks (data changed,
  what to reset to repeat a test).
- A table DIV · status · type (code / documentation / no action).
- Under each DIV, the response: what was decided, what changed (commit SHA), how it was verified, and
  when the dev did not follow QA's suggestion, why.

Only claim "fixed" for a commit that exists on the branch and was verified; otherwise say "planned".
The user sends the response; this skill never posts or sends it.

## 6. Record

`state.md`: phase `qa` (or `fixes` while fixing), history line with counts by verdict, next steps (fixes
to implement, questions to send, response to deliver).
