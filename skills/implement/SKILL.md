---
name: implement
description: Implements an approved plan task by task - test first, the repository's recipes and rules, build and tests after each task, plan and state updated with evidence. When the user authorizes a run, goes on by itself through commits, validation, UI check, review and fixes up to the open PR, stopping only at defined limits. Use when the user says to start implementing, continue the implementation or the run, do the next task, go to the PR, or implement T-xx.
argument-hint: "[work item id] [T-xx | --next | --all]"
---

# devline: implement

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md`,
`${CLAUDE_PLUGIN_ROOT}/references/work-item-folder.md` and
`${CLAUDE_PLUGIN_ROOT}/references/repo-profile.md`.

## Run limits

A **run** takes the approved tasks to an open PR on one authorization. It exists while `state.md` has a
`run` block and is active while `run.status` is `active`. Only what this skill does or calls then is
inside the run: a skill the user calls directly, `T-xx` and `--next` ask as usual. These limits hold
until the block is removed, also after the conversation is compacted.
After a compaction or in a new session, read `state.md` and `plan.md` again before the next action.

- The authorization covers what the question listed under "I will", plus what the user granted at a stop
  (`run.covers`), for one PR. Nothing else.
- Never: merge, `git push --force`, `git add -A`, `git add .`, `git commit -a`, `git stash`, or a branch
  switch after the start. Never stage a file listed in `run.never_commit`. Never print a
  `security.never_read` file: `git diff`, `git show <commit>` or `git log -p` without file names do.
- A file belongs to a task when the plan names it, or when it is the test of, is generated from, or only
  registers (project file, index) a file the plan names.

**Stop and ask** when:

1. a write to a shared database is neither in the question nor in `run.covers`: a test row, a loose
   script, saving in the app, a test written only to change data. A database is shared unless the profile
   or the user says it exists only on this machine;
2. a fix changes a script that a test of this work item already applied to a shared database, whatever
   attempts or rounds are left;
3. the behavior or text would differ from what the spec or a decision says; or the work needs a table,
   column or dependency the plan does not have; or it changes a file that belongs to no task of this PR;
4. a difference from the original spec remains after the fix, or you would suggest accepting one;
5. the attempts of a task (2) or the rounds of the run (2) are used up and a confirmed error remains;
6. a failure that was not in the baseline has a cause unrelated to the change, tests are skipped
   because of the environment, or the filter ran far more tests than before, new ones aside;
7. a login or a manual check planned in the spec is needed (ask for both together, once, in the single
   stop of the run; again only if the login drops), or the environment is down;
8. a file already changed locally is also changed by the plan; the branch cannot be switched to; the
   server refused the push, or the session refused the push or the PR (ask once, with the exact action);
   the pre-flight has a block the run cannot clear; or the plan's previous PR is not merged.

Anything else that keeps the result the spec and the decisions describe, in files of this PR's tasks,
does not stop: record it in `plan.md`, go on, and list it in the summary and in the PR.

Before asking, write the stop to `run` (`status: waiting`, `step`) and to **Now**, and name any test row
not deleted yet. Give options and one recommendation. The answer resumes the run (`status: active`): if
it changes the spec or the plan, record it with `/devline:decisions` and update both files. No re-plan,
no second authorization.

A message in the middle of a run: a question → answer and go on in the same turn; a change → apply limit
3, the message is the answer; "wait" → record where it is and stop, the authorization stays; "cancel",
or a new branch, base or goal for the work item → end the run: remove the block, leave one line in
History, and say which test rows were not deleted.

## 1. Gates (all required)

1. `spec.md` and `plan.md` exist with status `approved`. If either is a draft, or decisions after the
   approval change them (`decisions.md` dates vs. the gate date), stop: re-plan with
   `/devline:spec-plan`. A decision whose origin says "at a stop of the run" does not count.
2. There is a `run` block: continue it from `run.step` (section 8, "Resuming"). With `T-xx` or `--next`,
   do only that, outside the run.
3. No `run` block, and called without `T-xx`, `--next` or `--all`: offer the run, unless History has "run
   declined for PR n" for this PR and the user is not asking for it now. Without
   `source_check: clean`, do the check of `/devline:spec-plan` section 4 first. Ask the question of its
   section 5 with the options "Go to the PR" and "Only the next task". "Go to the PR": add the gate
   `run-to-pr`, create the `run` block as described there and go to section 8. "Only the next task": add
   "run declined for PR n" to History and do the next task (that answer is the start).
4. Otherwise the user said, in this conversation, to **start implementing** (or to continue). Approval of
   the plan is not that. "Don't start yet" holds until lifted. Record the start as a gate, quoting.
5. Scope: `T-xx` (that task), `--next` (first pending task whose dependencies are done, default), `--all`
   (every pending task in order, stopping at the first problem).

When work starts, set phase `implementation` in `state.md`.

## 2. Workspace

In a run, the start in section 8 replaces this section.

- **Exact branch**: the branch in `plan.md`. If it does not exist, offer to create it from
  `origin/<base>` after `git fetch` (show the command). If the current checkout is on another branch,
  ask: switch (stash local-only files listed in `security.local_only_files`) or use a worktree. Never
  write to a branch other than the planned one.
- `git status`: unrelated uncommitted changes → ask before touching anything.
- Up to date with `origin/<branch>` (pull `--ff-only` if behind, with permission when it changes files).

## 3. Baseline (first task of each PR)

If `validation.baseline_before_implement` is true (default) and `validation.md` has no baseline for this
PR: run the plan's test command and filter **before any change** and record passed/failed/skipped with the
SHA and the filter. Zero tests is accepted here. Pre-existing failures are recorded as such, so they are
not blamed on this work later.

`commands.test_writes` empty or missing, and neither the plan nor `run.covers` says it: ask what the tests
write before running them for the first time, and offer to save the answer.

## 4. Each task

1. Re-read the task, its ACs/RNs in `spec.md` and the original spec section they come from. Messages are
   copied from the spec verbatim.
2. Open the similar code named in the plan and follow its pattern. If a recipe is listed, invoke that
   skill and follow it.
3. **Test first**: write the test the plan names; run it and **see it fail for the right reason**. A test
   that passes before the change proves nothing: fix the test. Follow `superpowers:test-driven-development`
   (principle 12) for the red-green cycle; the test to write is still the one in the plan.
4. Implement the change. Respect `security.never_read` (never open or diff), `security.forbidden_commands`
   (never run), and the repository rules listed in `spec.md`.
5. Run build (`commands.build`) and the task's verification. Then the area's tests
   (`commands.test` + `test_filter`). Report passed/failed/**skipped**; skips above the baseline
   invalidate the result (`commands.warn_on_skipped`), and zero tests run is a failure. A failure you do
   not understand: use `superpowers:systematic-debugging` to find the root cause before changing code.
6. Run `filter-rules.ps1` on the files the task touched (list written with the file-writing tool, and
   `-ExcludeList`; see `rule-format.md`) and check the `error` rules yourself against the diff. Fix
   violations now.
7. Update `plan.md` (task status `done (<sha or "uncommitted">, <test result>)`) and `state.md` (Now,
   History).

## 5. Without a run, stop and ask when

- the task needs a file, structure or behavior the plan does not have;
- the spec and the code disagree, or a decision seems wrong in practice;
- a test outside the area starts failing;
- a recipe or rule cannot be followed as written.

State what you found, the options and your recommendation. Do not "solve it on the way": a deviation
becomes a decision (`/devline:decisions`) and, if it changes the plan, a plan update with approval.

## 6. Commit

- Without a run: only when the user says to commit, showing the files and the message first. Push needs
  another yes.
- In a run: one commit per task and one per set of fixes, without asking.
- Always: `git add <files>` by name, then `git commit -m <message> -- <files>`, so that a file the user had
  already staged stays out. Nothing outside the task, local-only or built. Message per
  `conventions.commit`, in `conventions.language`, referring to the work item. No AI attribution when
  `conventions.ai_attribution: forbidden`.

## 7. Wrap up

Before reporting a task as done, apply `superpowers:verification-before-completion`: the claim must
rest on the command output of this session, not on an earlier one.

Without a run, after these tasks: tasks done (with test counts), tasks left, deviations recorded. When all
are done, set phase `validation` and suggest `/devline:validate`. In a run, go on to the validation.

## 8. The run

Update `run.step` at each step. Invoke the skills with the Skill tool; they give the result back and the
run goes on in the same turn. Only a limit, or step 7, ends the turn.

1. **Start.** `git fetch`; check the base and that the previous PR of the plan is merged. Create the
   branch from `origin/<base>`, or switch to it. Compare the files already changed with the plan: those of
   a task `done (uncommitted)` → commit them first; one the plan also changes → ask whether it goes in the
   commit, the user takes it out, or the task is dropped; the rest → `run.never_commit`. Then the baseline, also in `run.baseline`.
2. **Tasks**: section 4 for each task of `run.tasks`, then its commit; put its SHA in the task status.
3. **Validation**: `/devline:validate --no-e2e`.
4. **UI, static**, if a view changed: `/devline:ui-check --static`.
5. **Review**: `/devline:pr-review --target <base>`.
6. **Fixes.** A confirmed error must be fixed; a difference from the original spec is an error. A warning
   only if it is simple and in files of this PR's tasks; the others go to the PR. A wrong finding is
   refused with evidence from the code, stays in the report and in the summary. One round = the fixes, one
   commit, and the new check; count it in `run.rounds` when it begins. If the user says to continue after the last round, there is one more.
7. **Single stop**, if this PR needs a login, test rows, an action that saves or a manual check: open the
   app at the login screen and ask for everything together. What is granted goes to `run.covers`; "open
   without it" goes to `run.waived` and to the PR's risks.
8. **Screen**, if a criterion completed in this PR needs the app or a view changed:
   `/devline:validate --only e2e`, then `/devline:ui-check`. A defect: fix, check and repeat this step
   without a new stop, unless the login dropped; it counts as a round. Delete the test rows after the last
   pass (`run.test_data`).
9. **PR**: `/devline:pr-open --target <base>` (pre-flight, push, creation, re-read).
10. **End**: remove the `run` block, phase `pr`, one line in History. Summary: a merge conflict on the
    server first, if any; link; PR text; commits; tests passed, failed, skipped; deviations; findings
    refused; what was not verified; merge status on the server.

**Evidence is for the current commit.** After a fix: build and the area's tests again; the review covers
only this branch's files changed since the reviewed commit; the audit repeats the items whose files
changed; the screen check repeats the screens affected. A manual check affected goes to the PR's risks as
"not redone after the fix".

**Resuming in a new session.** Say in one line what is authorized. If a question was waiting, ask it again
and wait. With `step: start`, do step 1 in full; after that step, do not create the branch or
measure the baseline again. A changed file outside
`run.never_commit`: of a task done and not committed → commit; of the task in progress → continue; of none
→ `run.never_commit`.

**Refused by the session** (push or PR): ask once with the exact action; refused again, hand over the
command and stop. **Refused by the server**: `git fetch`, show the difference, stop.

**Build or test in the background**: say in one line what is running and since when, and go on when it
ends. It is not a stop.

**Security review by another plugin**, only if one started in this session: wait a few minutes between the
push and the PR. Its finding is a review finding; no result → the PR says "not verified".
