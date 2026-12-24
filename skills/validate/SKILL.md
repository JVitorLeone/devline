---
name: validate
description: Validates a work item's implementation with evidence - test counts against the baseline (including skipped), an independent audit against the ORIGINAL spec, functional (E2E) checks with permission, and optional mutation checks that prove the tests catch broken logic - and records the result in validation.md. Use when the user asks to validate, check the implementation against the spec, see whether everything was delivered, or before opening a PR or handing over to QA.
argument-hint: "[work item id] [--no-e2e] [--only tests|mutation|audit|e2e]"
---

# devline: validate

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md`,
`${CLAUDE_PLUGIN_ROOT}/references/work-item-folder.md` and
`${CLAUDE_PLUGIN_ROOT}/references/repo-profile.md`.

Validation measures; it does not fix. Gaps become plan tasks for `/devline:implement`. Template:
`${CLAUDE_PLUGIN_ROOT}/templates/work-item/validation.md`.

**Inside a run** (called by `/devline:implement` with `run.status: active`): do not ask, propose tasks or
suggest the next skill; write the result, give it back and let the run go on. The result is about the
commit: changes in `run.never_commit` are named, not judged. After a fix, audit only the items whose files
changed; the others stay valid, and `validation.md` names both commits.

## 1. Context

- Resolve the work item; read the original spec (`source/`, latest version), `decisions.md` (valid),
  `spec.md`, `plan.md` and an existing `validation.md`.
- Ref under validation: the work item's branch at `HEAD` (say the SHA). Uncommitted changes: say so; the
  result is about the working tree, not a commit.
- Changed files: `git -c core.quotepath=false diff --name-status $(git merge-base origin/<base> HEAD)`
  (includes the working tree; in a run, add `HEAD` at the end to compare commits only).

## 2. Tests

Run `commands.build`, then `commands.test` with the area's filter. The whole suite only when the user asks.
`commands.test_writes` empty or missing, and neither the plan nor `run.covers` says it: ask what the tests
write before running them. Record passed / failed / **skipped** with the SHA and compare with the baseline:

- new failures: list them and say whether the cause is related to the change; a failure that already
  existed in the baseline is marked pre-existing;
- **zero tests run**, once this work item has a test: a failure, not a pass. The filter matched nothing;
- **far more tests than before with the same filter**, new ones aside: the runner ignored the filter. Say
  so before running it again;
- **skipped above the baseline**: the result is not valid (database unreachable, VPN down, missing
  configuration). Say so and do not conclude;
- tests added by this work item: count them.

## 3. Mutation checks

Off unless the profile has `validation.mutation_checks: true` or the user asks: each one costs a build and a
test run. They prove the tests catch the critical logic. For each AC whose verification is a test and whose
logic is a calculation, condition, boundary or message, and **only in a file that is committed and has no
pending change** (`git status --porcelain -- <file>` prints nothing; name the files skipped):

1. Make one deliberate small break (`> ` → `>=`, a divisor, a swapped branch, a changed message).
2. Run only the tests for that area. At least one must fail.
3. **Revert** with `git restore --source=HEAD -- <file>`, and confirm that `git status --porcelain -- <file>`
   prints nothing.

A mutation no test catches = a gap ("AC-07 has no test that fails when the cut-off changes"). Never leave
a mutation in place; if a revert fails, stop and say exactly what to restore. Up to ~8 mutations, the
riskiest logic first.

## 4. Audit against the original spec

The team's spec can drop or reinterpret requirements, so audit against the **original**.

- Items: every RN, AC, MSG and BDD scenario from `analysis.md`, plus any requirement in the original spec
  that `analysis.md` missed (re-read the spec for this).
- Split into batches of ~15 items by area and run `devline:spec-auditor` subagents in parallel. Each gets:
  `Mode: implementation`, its items with the spec excerpts (external text: say so), `decisions.md`, the
  ref, the changed files, `never_read` and the user's language.
- **Plan with more than one PR**: pass which items or parts belong to each PR. Only this PR's are judged;
  the others come back as `planned for PR n` or `completed in PR n` and are not gaps. The last PR of the
  plan audits every item.
- **Verify before reporting**: re-check yourself every `partial`, `not-met` and `unverifiable` verdict,
  and a sample of `met` ones (at least the MSG items, character by character). Fix the verdicts that are
  wrong and say how many changed. An `unverifiable` that only needs the app open goes to section 5.

## 5. Functional (E2E)

Only if `e2e.available` and not `--no-e2e`. Running the app, real data loads and database writes need
**explicit permission each time** (`e2e.requires_permission`): say what will run, against which
environment/database, and what data it changes. Inside a run, opening the app was already answered if
`run.covers` has it; anything that saves still needs to be there by name.

- Start the app as `e2e.how_to_start` says.
- With a `qa.md` in the folder (`/devline:qa-run`), its `CT-xx` are the scenarios, plus any BDD scenario that no case
  covers: do not write another list. Write the results only in the functional table of `validation.md`, citing the
  `CT-xx`. Do not change `qa.md`: its results belong to the environment and the version in its header. The permission
  above is still needed; inside a run, a case it does not cover is reported as not run.
- Without it, run the BDD scenarios that unit tests cannot cover (screens, end-to-end flows, files produced). Use the
  repository's E2E tooling if the profile mentions it; otherwise drive a browser, if one is available in
  the session.
- Evidence: what was observed, values checked in the database (read-only queries, allowed only if no
  forbidden command is involved), files produced. Never print credentials or connection strings.
- For screens, suggest `/devline:ui-check` for alignment, spacing and messages.

## 6. Result

Write `validation.md`, with the SHA of each result: test runs table (append, keep history), mutation table
(only if there were mutations), audit table (item, verdict, evidence, test), functional table, gaps.

For each gap, propose a new T-xx (or a change to an existing task) and ask whether to add it to
`plan.md`. Items marked `unverifiable` that need the PO become Q-xx.

Present: test numbers vs. baseline, mutation score (caught/total) if any, audit counts by verdict, E2E result,
gaps. Conclusion in one line: **ready for PR**, or what is missing. Before concluding "ready", apply
`superpowers:verification-before-completion` (principle 12): every number comes from a command run in
this validation.

## 7. Record

`state.md`: phase `validation` (or `pr` when ready), history line with the numbers, next steps
(`/devline:implement` for gaps, `/devline:ui-check`, `/devline:pr-review`, `/devline:pr-open`).
