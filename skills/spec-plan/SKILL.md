---
name: spec-plan
description: Writes the work item's spec (what, with verifiable acceptance criteria) and plan (how - tasks with files, test first, verification, recipes, PR slicing) from the analysis and the decisions, and records the user's approval. Use when the user asks for the spec and plan, to plan the implementation, to break the work into tasks, or to re-plan after new decisions.
argument-hint: "[work item id]"
---

# devline: spec and plan

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md`,
`${CLAUDE_PLUGIN_ROOT}/references/work-item-folder.md` and
`${CLAUDE_PLUGIN_ROOT}/references/repo-profile.md`.

Writes only to the work item folder. Nothing is implemented here.

## 1. Preconditions

- Resolve the work item. `analysis.md` must exist (otherwise suggest `/devline:spec-analyze`).
- Read the original spec in `source/` (latest version), `analysis.md`, `decisions.md` (valid only),
  `po-questions.md`, and an existing `spec.md`/`plan.md` (re-plan: keep IDs and done tasks).
- **Open blocking questions**: list them and stop, unless the user decides to go ahead on assumptions. In
  that case each assumption becomes a decision with origin `assumption pending PO (Q-xx)` through the
  `/devline:decisions` flow (quote the user), and the spec lists it under Assumptions.

## 2. Spec (`spec.md`)

Template `${CLAUDE_PLUGIN_ROOT}/templates/work-item/spec.md`. It says **what**, derived from the original
spec plus valid decisions, never from memory of the chat:

- Every RN and AC in `analysis.md` is in the spec, changed by a D-xx (cited), or listed as out of scope
  with the reason. Nothing disappears silently.
- Every AC says **how it will be verified** (unit, integration, E2E, manual) — this drives the plan and
  `/devline:validate`.
- Messages: the exact text and where it will be stored (resource key, file) following the project's
  existing pattern.
- Data changes: new/changed structures, scripts, seed data.
- **Repository rules that apply**: write the planned files to a list and run
  `${CLAUDE_PLUGIN_ROOT}/scripts/filter-rules.ps1` with the profile's `review.rules` (and base rules if
  enabled). List the `error` rules (and PR-level ones) that match, one line each. Writing code that
  breaks them later costs a review round.

## 3. Plan (`plan.md`)

Template `${CLAUDE_PLUGIN_ROOT}/templates/work-item/plan.md`.

- **Delivery**: branch name from `branches.feature_pattern`, base branch (ask if more than one is
  plausible; never guess), number of PRs. If the profile has `pr_slicing`, map each planned file to a
  slice and plan one PR per slice in dependency order.
- **Test baseline**: the test command and filter that cover the area, to be recorded before the first
  change.
- **Tasks T-xx**, small enough to finish and verify on their own. Each has: ACs/RNs covered, files
  (new/changed, real paths from the analysis references), the recipe to use (profile `recipes`), the
  **test to write first**, the change, the verification command with expected result, dependencies.
- Follow the pattern of the similar screen/service found in the analysis; name it in the task.
- Order: data layer and contracts first, then logic, then UI, then messages/resources, then tests that
  span tasks. Mark tasks that are independent.
- **Risks and rollback**: migrations, existing data, permissions, performance, other work items touching
  the same files (`git log` of other branches if known).

Check coverage before presenting: every AC is covered by at least one task, every task covers at least
one AC or is infrastructure for one.

## 4. Present and approve

Show: the spec summary, the AC → T table, the task list (one line each), the files touched, the rules
that apply, risks, assumptions. Ask for approval of **spec and plan**.

- Changes requested: apply and present again. **Adjusting is not approving.**
- Approval: set both files' status to `approved (<date>, "<user's words>")` and add a gate to
  `state.md` (`what: "spec and plan"`, quote). Approval of the plan **is not** permission to start
  implementing: `/devline:implement` asks for that separately.

## 5. Record

`state.md`: phase `spec-plan` (or `implementation` only after the user says to start), branch and base,
history line, next step `/devline:implement`.
