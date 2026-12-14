---
name: implement
description: Implements an approved plan task by task - test first, the repository's recipes and rules, build and tests after each task, plan and state updated with evidence - and stops at any deviation from the plan. Commits only when told. Use when the user says to start implementing, continue the implementation, do the next task, or implement T-xx.
argument-hint: "[work item id] [T-xx | --next | --all]"
---

# devline: implement

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md`,
`${CLAUDE_PLUGIN_ROOT}/references/work-item-folder.md` and
`${CLAUDE_PLUGIN_ROOT}/references/repo-profile.md`.

## 1. Gates (all required)

1. `spec.md` and `plan.md` exist with status `approved`. If either is a draft, or decisions after the
   approval change them (`decisions.md` dates vs. the gate date), stop: re-plan with
   `/devline:spec-plan`.
2. The user said, in this conversation, to **start implementing** (or to continue). Approval of the plan
   is not that. "Don't start yet" holds until lifted. Record the start as a gate in `state.md`, quoting.
3. Scope of this run: `T-xx` (that task), `--next` (first pending task whose dependencies are done,
   default), `--all` (every pending task in order, stopping at the first problem).

## 2. Workspace

- **Exact branch**: the branch in `plan.md`. If it does not exist, offer to create it from
  `origin/<base>` after `git fetch` (show the command). If the current checkout is on another branch,
  ask: switch (stash local-only files listed in `security.local_only_files`) or use a worktree. Never
  write to a branch other than the planned one.
- `git status`: unrelated uncommitted changes → ask before touching anything.
- Up to date with `origin/<branch>` (pull `--ff-only` if behind, with permission when it changes files).

## 3. Baseline (first task only)

If `validation.baseline_before_implement` is true (default) and `validation.md` has no baseline: run the
plan's test command and filter **before any change** and record passed/failed/skipped with the SHA.
Pre-existing failures are recorded as such, so they are not blamed on this work later.

## 4. Each task

1. Re-read the task, its ACs/RNs in `spec.md` and the original spec section they come from. Messages are
   copied from the spec verbatim.
2. Open the similar code named in the plan and follow its pattern. If a recipe is listed, invoke that
   skill and follow it.
3. **Test first**: write the test the plan names; run it and **see it fail for the right reason**. A test
   that passes before the change proves nothing: fix the test. Follow `superpowers:test-driven-development`
   (principle 12) for the red-green cycle; the test to write is still the one in the plan.
4. Implement the change. Respect `security.never_read` (never open), `security.forbidden_commands`
   (never run), and the repository rules listed in `spec.md`.
5. Run build (`commands.build`) and the task's verification. Then the area's tests
   (`commands.test` + `test_filter`). Report passed/failed/**skipped**; skips above the baseline
   invalidate the result (`commands.warn_on_skipped`). A failure you do not understand: use
   `superpowers:systematic-debugging` to find the root cause before changing code.
6. Run `filter-rules.ps1` on the files the task touched and check the `error` rules yourself against the
   diff. Fix violations now.
7. Update `plan.md` (task status `done (<sha or "uncommitted">, <test result>)`) and `state.md` (Now,
   History).

## 5. Stop and ask when

- the task needs a file, structure or behavior the plan does not have;
- the spec and the code disagree, or a decision seems wrong in practice;
- a test outside the area starts failing;
- a recipe or rule cannot be followed as written.

State what you found, the options and your recommendation. Do not "solve it on the way": a deviation
becomes a decision (`/devline:decisions`) and, if it changes the plan, a plan update with approval.

## 6. Commit (only when told)

When the user says to commit:

- Show the files and the message first. Message per `conventions.commit`, in `conventions.language`,
  referring to the work item. No AI attribution when `conventions.ai_attribution: forbidden`.
- Do not stage files outside the task, local-only files, or generated output.
- Push is a separate gate.

## 7. Wrap up

Before reporting a task as done, apply `superpowers:verification-before-completion`: the claim must
rest on the command output of this run, not on an earlier one.

After the run: tasks done (with test counts), tasks left, deviations recorded. When all tasks are done,
set phase `validation` and suggest `/devline:validate`.
