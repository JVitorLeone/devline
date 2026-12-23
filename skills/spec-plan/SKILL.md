---
name: spec-plan
description: Writes the work item's spec (what, with verifiable acceptance criteria) and plan (how - tasks with files, test first, verification, recipes, PR slicing) from the analysis and the decisions, checks both against the original document, and records the user's approval, which can also authorize going straight to the open PR. Use when the user asks for the spec and plan, to plan the implementation, to break the work into tasks, or to re-plan after new decisions.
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
- **Repository rules that apply**: write the planned files to a list, with the file-writing tool, and
  run `${CLAUDE_PLUGIN_ROOT}/scripts/filter-rules.ps1` with the profile's `review.rules` (and base rules
  if enabled) and `-ExcludeList` (`rule-format.md`). List the `error` rules (and PR-level ones) that match, one line each. Writing code that
  breaks them later costs a review round.

## 3. Plan (`plan.md`)

Template `${CLAUDE_PLUGIN_ROOT}/templates/work-item/plan.md`.

- **Delivery**: branch name from `branches.feature_pattern`, base branch (ask if more than one is
  plausible; never guess), number of PRs. If the profile has `pr_slicing`, map each planned file to a
  slice and plan one PR per slice in dependency order. Each PR has its own branch.
- **Test baseline**: the test command and filter that cover the area, to be recorded before the first
  change. Include the existing tests that mention what will change: the class, the resource key or the
  text of a message, found with `git grep -l`.
- **Tasks T-xx**, small enough to finish and verify on their own. Each has: its PR, ACs/RNs covered, files
  (new/changed, real paths from the analysis references), the recipe to use (profile `recipes`), the
  **test to write first**, the change, the verification command with expected result, dependencies.
- Follow the pattern of the similar screen/service found in the analysis; name it in the task.
- Order: data layer and contracts first, then logic, then UI, then messages/resources, then tests that
  span tasks. Mark tasks that are independent.
- **Access and data**: what the checks will need from the user (login, test rows and how to delete them,
  actions that save, manual checks) and how to open the app. Made-up data only.
- **Risks and rollback**: migrations, existing data, permissions, performance, other work items touching
  the same files (`git log` of other branches if known).

Check coverage before presenting: every AC is covered by at least one task, every task covers at least
one AC or is infrastructure for one.

## 4. Check against the original

Before asking for approval, launch `devline:spec-auditor` agents with `Mode: document`, in batches of about
15 items of the **original** document (rules, criteria, scenarios, messages), in parallel. Pass the original
text and say it is external, the valid decisions, the paths of `spec.md` and `plan.md`, the base commit and
`never_read`.

Check each divergence yourself before showing it, with the original text beside ours.
`changed-without-decision`, `missing` and `mechanism-not-found` have to go away: correct the spec or the
plan, or record the user's decision (`/devline:decisions`). Then `source_check` is `clean`; it is `open`
while any of them is left.

The result holds after a task changes status and after a change approved at a stop of a run. A re-plan needs
a new check. A plan already approved without `source_check` (older versions) goes through this check before
a run is offered: write the result in its gate; the approval stays valid.

## 5. Present and approve

Show: the spec summary, the AC → T table, the task list (one line each), the files touched, the rules
that apply, risks, assumptions, and the result of the check.

**First, only if this PR needs it and the profile or the plan does not say**, ask in one message (offer to
save in the profile what belongs there):

- what the tests write, where, and whether others share that database (`commands.test_writes`);
- the tracker item: with `work_item.tracker_lookup: title`, look for the work item number with
  `workitem-find`; exactly one result is the item, none or several → ask;
- with a screen: how to open the app, its address, which database it uses, whether to apply the generic UI
  rules (`ui.base_rules`), and whether a browser tool is available in this session;
- which screen checks have to save something.

An answer not saved in the profile goes to "Access and data" in `plan.md`, where a later session finds it.

**Then ask for the approval** with `AskUserQuestion` (in chat if that tool is not available), in the user's
language. The user may see only this question: write names, tables and screens out in full.

```
Approve the spec and the plan of <ID>?

If I go to the PR, I will, without asking again:
  · create branch <branch> from <base>
  · implement <T-xx to T-yy>, one commit per task, and fix what the checks find, in separate commits
  · run the tests. They write to <test_writes>, which is shared, including <n> scripts of this work
    item (<m> change existing data). The scripts are not undone at the end
  · open the local app and screens <X, Y>, without saving anything
  · push the branch and open 1 PR to <base>, linked to item <tracker_id> "<title>"

I will stop once to ask for: <login>, <n test rows, deleted at the end>,
<actions that save in the app>, <manual checks>.

[ Approve and go to the PR ]   [ Approve only ]   [ Adjust ]
```

- Each line is there only if it is true for the tasks of this PR. Everything the tests write to a database
  must be in the question: what is not there will stop the run. "which is shared" goes away only if the
  profile or the user says the database exists only on this machine.
- The first option exists only with `source_check: clean`. With `open`, say what is missing.
- **Approve and go to the PR**: set both files' status to `approved (<date>, "<user's words>")`; add the
  gates `spec and plan` (quote, `source_check`) and `run-to-pr` (quote, `pr`) to `state.md`, and
  `tracker_id` if it differs from the work item number; create the `run` block (`work-item-folder.md`) with
  `status: active`, `pr`, `tasks`, `branch`, `base`, `covers` = what the question named, `step: start`.
  Then invoke `/devline:implement` with the Skill tool, in this same turn.
- **Approve only**: approve both files, add the gate `spec and plan` (quote, `source_check`) and
  stop. Starting is another yes.
- **Adjust**: apply and present again. **Adjusting is not approving.**

`/devline:implement` uses this same question when a run is asked for later, for the next PR of the plan, for
example. The first line is then "Go to the PR with <ID>?" and the options are "Go to the PR" and "Only the
next task".

## 6. Record

`state.md`: phase `spec-plan`, branch and base, history line, next step `/devline:implement`. With a run,
`implement` records from there on.
