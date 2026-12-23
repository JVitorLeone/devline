---
name: pr-open
description: Opens a pull request on Azure DevOps or GitHub after pre-flight checks (branch, target, predicted conflicts, PR slicing, conventions, local review) with a standardized title and description built from the work item folder in Obsidian. Use when the user asks to open, create or prepare a PR, or to write a PR description (also to update an existing PR's description with --update).
argument-hint: "[--target <branch>] [--draft] [--update <PR number>]"
---

# devline: open a PR

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md`,
`${CLAUDE_PLUGIN_ROOT}/references/platforms.md` and `${CLAUDE_PLUGIN_ROOT}/references/work-item-folder.md`.

Talk to the user in their `language`; the PR title and description go in the profile's
`conventions.language`.

**Inside a run** (called by `/devline:implement` with `run.status: active`): the target is `run.base`. A
missing check that is not in `run.waived` is not a question: run it. When nothing blocks, push the branch
(`git push -u origin <branch>`) and create the PR without showing the text first; it goes into the final
summary. A block the run cannot clear is a stop. "Risks and open items" of the PR lists: `run.waived`, what
was "not redone after the fix", warnings not fixed, deviations recorded, and what could not be verified.

## 1. Context

- Profile and config (no profile: `/devline:setup`).
- Current branch = source. Work item from the branch, if any.
- Target: `--target`; otherwise the `base` in `state.md`; otherwise ask among
  `branches.common_targets`. Use exactly the given ref.

## 2. Pre-flight

Run everything and show a single table (✅ / ⚠️ / ❌). ❌ items block until the user decides.

| Item | How | Blocks when |
|---|---|---|
| Working tree | `git status --porcelain` (ignore `security.local_only_files` and `run.never_commit`) | uncommitted changes that look like part of the work |
| Branch pushed | `git rev-parse @{u}` and `git status -sb` | no upstream or unpushed commits (push only when told; inside a run it is the next step, not a block) |
| Branch name | `branches.feature_pattern` and `work_item.id_regex` | outside the pattern (⚠️) |
| Up to date with target | `git fetch origin <target>`; `git rev-list --count HEAD..origin/<target>` | — (informative) |
| Predicted conflicts | `git -c core.quotepath=false merge-tree --write-tree --name-only origin/<target> HEAD` | lists conflicts (❌) |
| Slicing | files from `git -c core.quotepath=false diff --name-only $(git merge-base origin/<target> HEAD) HEAD` against `pr_slicing` | an exclusive group mixed with other files (❌, propose the split) |
| Forbidden files | `forbidden-file-in-pr` rule (`base-rules`) | any occurrence (❌) |
| Commits | `git log --format=%s%n%b origin/<target>..HEAD` against `conventions.commit` and `ai_attribution` | forbidden attribution (❌); convention (⚠️) |
| Local review | report in the work item's `reviews/` for the current SHA | no review: offer `/devline:pr-review` now; confirmed open `error` (❌) |
| Tests | evidence in `validation.md` for the current SHA | none: offer to run `commands.test` (⚠️) |
| Audit | audit table in `validation.md` for the current SHA, or for an earlier one plus the items whose files changed since | none: offer `/devline:validate --only audit` (⚠️); an open `partial` or `not-met` (❌) |
| Screen check | only if a view changed: `reviews/ui-<date>-<short sha>.md` for the current SHA, or for an earlier one plus the screens changed since | none: offer `/devline:ui-check` (⚠️); an open `error` (❌) |

Fixes that rewrite history (changing a pushed commit message, removing a file from an old commit) need a
force push: only propose them, explaining the impact.

**Is there already an open PR** from this source to this target (`active-prs -Target <target>`,
`gh pr list --head <source>`)? Check that the last commit is pushed, read that PR, record it and go to
"After creating" instead of creating another.

## 3. Title

Follow `conventions.pr_title` (e.g. `{type}({id}): {description}`):

- `type`: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`..., from the diff and the work item.
- `id`: from the work item (branch name or folder).
- `description`: imperative, lowercase, no trailing period, in `conventions.language`.

## 4. Description

Fill `${CLAUDE_PLUGIN_ROOT}/templates/pr-description.md` with:

- **Context**: work item (link), title and goal, from the work item folder or the spec source.
- **What changed**: by functional area, from the diff and `plan.md`. No file list.
- **Decisions**: only those a reviewer needs, from `decisions.md` (never revoked ones).
- **How to test** and **Evidence**: from `spec.md`/`validation.md`; test counts including skipped.
- **Risks and open items**: what was left out or not verified. Never omitted.

Without a work item: build it from the diff and the commits, and ask for the context in one sentence.

Count the characters. Above `conventions.pr_description_limit`: condense (rules in the template comment)
and count again. Write title and description to UTF-8 `.md` files in the scratchpad and a copy to the
work item's `pr.md`.

## 5. Confirm and create

Show: source → target, title, full description, linked work items, draft or not. Wait for the "yes" (inside
a run, the authorization already covers it).

**Item to link:** `tracker_id` in `state.md`; without it, the work item number when
`work_item.tracker_lookup` is `id` (default). With `title` and no `tracker_id`, find it with
`workitem-find -Text <number>`; none or several: ask, or open without the link and say so.

- Azure DevOps: `ado.ps1 -Action pr-create -Source <source> -Target <target> -TitleFile <t.md>
  -ContentFile <d.md> -WorkItems <ids> [-Draft] -DescriptionLimit <limit>`.
- GitHub: `gh pr create --base <target> --head <source> --title "<title>" --body-file <d.md> [--draft]`.
  When the work item is an issue: `Closes #<n>` in the body of the last PR of the plan, `Refs #<n>` in the
  earlier ones (`platforms.md`).

Write blocked by the session: follow "When the write is blocked" in `platforms.md`.

### After creating

Re-read the PR (`-Action pr` / `gh pr view`), check the title and the start of the description, and show the
link in Markdown. Then:

- **Merge on the server.** Read again, for up to 30 seconds, while `mergeStatus` is empty, `notSet` or
  `queued` (GitHub: `mergeable` is `UNKNOWN`). Name `conflicts`, `rejectedByPolicy` or `failure` first in
  the answer. Still not final: say "not calculated yet", never "no conflicts".
- **Links.** Compare the items asked for with `workItems` (GitHub: `closingIssuesReferences`, only for
  `Closes`). One missing: say so. `workItemsError` not empty: say that the link could not be checked.

## `--update <pr>`

Steps 3 and 4 on the existing PR (reading the current title and description), showing before and after;
update with `-Action pr-update` after the "yes".

## Record

In the work item: `prs` and `phase: pr` in `state.md`, a History line with the link, and the creation
gate quoting the user (in a run, the gate `run-to-pr` already is it).
