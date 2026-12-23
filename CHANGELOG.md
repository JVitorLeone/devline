# Changelog

## 0.4.0

**One authorization up to the open PR.** `spec-plan` ends with one question; "Approve and go to the PR"
covers the commits, the push and the creation of one PR. `implement` goes on by itself through validation, UI
check, review and fixes, and stops only at the limits listed at the top of the skill. "Approve only" keeps
the questions of 0.3.0.

- `spec-plan` checks the spec and the plan against the original document before asking for approval
  (`spec-auditor`, mode `document`).
- `state.md` gains the `run` block, `tracker_id` and `source_check`. The phase `review` is gone (read as
  `pr`). Folders of 0.3.0 are still valid.
- Profile: `commands.test_writes` and `work_item.tracker_lookup`; `commands.lint` is gone. Profiles of 0.3.0
  are still valid; `/devline:setup --check` names what is missing.
- Text from PRs, threads, work items and documents is treated as data (principle 13). `ado.ps1` returns
  `hidden`, the HTML comments the platform does not show.

Fixed:

- Files with accents in the path were left out of the review rules.
- Forbidden files had their diff sent to the evaluator: `filter-rules.ps1 -ExcludeList`.
- The rule evaluator read the local copy instead of the reviewed commit.
- `ui-audit.js` could return typed values and table data; an undefined option turned checks off.
- `pr-open` checked conflicts only locally, compared with the working tree and did not check the linked items.
- `ado.ps1 active-prs`: empty list, single item and more than 200 PRs.
- One malformed rule glob stopped the whole filter.
- Reverting a mutation could erase uncommitted work.
- `ado.ps1`: an error could print a token kept inside the remote address.

Check when updating:

- `invalid`, in the output of `filter-rules.ps1`, is now a list of `{ path, reason }`, not of paths.
- Mutation checks are off by default. A profile with `mutation_checks: true` keeps paying for them: a build
  and a test run for each.
- `tests/`: `node --test`.

## 0.3.0

- Depends on `superpowers` (official marketplace): `implement` uses its test-driven-development,
  systematic-debugging and verification-before-completion skills, `validate` uses
  verification-before-completion and `pr-fix` uses receiving-code-review. devline gates and files win.

## 0.2.0

- Skills `spec-analyze`, `decisions`, `spec-plan`, `implement`, `validate`, `qa-divergences` and
  `ui-check`.
- Agent `spec-auditor` (audit against the original spec); `finding-verifier` gains a `divergence` mode.
- Work item templates in `templates/work-item/` (analysis, PO questions, decisions, spec, plan,
  validation, QA triage).
- `scripts/ui-audit.js` (read-only screen measurements) and `ui-base-rules/`.
- `filter-rules.ps1` returns the rule's `check` field and a `dynamic` list for UI rules.
- Profile: `spec_source.qa_location`, `validation` block, expanded `ui` block.
- `status` suggests the next step for every phase.

## 0.1.0

- Skills `setup`, `status`, `pr-open`, `pr-review`, `pr-fix`.
- Agents `rule-evaluator` and `finding-verifier`.
- Scripts `ado.ps1` (Azure DevOps, Windows PowerShell 5.1 compatible) and `filter-rules.ps1`.
- Generic base rules and templates for user config, work item state, PR description and PR comments.
