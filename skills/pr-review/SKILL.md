---
name: pr-review
description: Reviews a pull request (Azure DevOps or GitHub) or the current branch against the repository's review rules, with batch evaluation by subagents, adversarial verification of findings against the real code, and posting to the PR only after confirmation. Use when the user asks to review a PR, do a code review, "run the review" before opening a PR, or check a branch against the project rules.
argument-hint: "[PR number] [--no-post] [--target <branch>]"
---

# devline: review a PR

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md`,
`${CLAUDE_PLUGIN_ROOT}/references/rule-format.md` and `${CLAUDE_PLUGIN_ROOT}/references/platforms.md`.

Review is **read-only** on the repository: no checkout, stash, edit or commit. The only possible write is
posting to the PR, and only with confirmation.

Report to the user in their `language`; findings and anything posted to the PR go in the profile's
`conventions.language`.

## Modes

| Invocation | Target | Posts? |
|---|---|---|
| no number | current branch (`HEAD`) against the target | never |
| `<pr>` | PR on the profile's platform | after confirmation |
| `<pr> --no-post` | PR | never |

## 1. Context

1. Repository profile and user config (no profile: suggest `/devline:setup` and stop).
2. Rule folders: the profile's `review.rules`; if `review.base_rules: true`, include
   `${CLAUDE_PLUGIN_ROOT}/base-rules` **before** them (the repository rule wins on a repeated id). No
   folder available: say so and offer to run with the base rules only.
3. Work item: resolve from the branch (see `references/work-item-folder.md`). If there is one, the
   report is saved to its `reviews/` folder.

## 2. Diff

**Current branch:** target = `--target`, otherwise the `base` in `state.md`, otherwise
`branches.main`; if more than one target is plausible, ask. When on the target branch itself, stop:
there is nothing to review.

**PR:** metadata through the adapter (Azure DevOps: `ado.ps1 -Action pr`; GitHub: `gh pr view`). Show
title, author, source → target. Then:

```bash
git fetch origin <source> <target>
base=$(git merge-base origin/<target> origin/<source>)
git diff --name-status "$base" origin/<source>   # full list (save to a file in the scratchpad)
```

Reviewed ref = `origin/<source>` (or the `sourceCommit` SHA). Check that the local SHA matches the PR's;
if not, say which one was reviewed.

Exclude deleted files and binaries from evaluation (but keep them in the full list). Diff above 5000
lines: state the size and ask whether to continue.

## 3. Applicable rules

Write the changed paths (one per line) to a file in the scratchpad and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/filter-rules.ps1" `
  -RulesDir <folders...> -FileList <file> -Out <scratchpad>/rules.json
```

The rule → files mapping is the script's. Do not compute globs in your head.

Split into:

- **Batch**: `applicable` with `evaluation: batch`.
- **Inline**: `prLevel` (rules without glob) and `applicable` with `evaluation: inline`. Also inline: any
  rule whose body requires something a batch does not have (other PRs, the whole file list to decide,
  tools, an external knowledge base, a database), even without the field; in that case, suggest the user
  mark the rule `evaluation: inline`.

Non-empty `invalid`: list it in the report (a rule without valid front matter was not evaluated).

## 4. Batch evaluation

Per `category`, build one message with:

1. The full text of every rule in the category (read the file at `path`).
2. For each rule, its files and the diff of each (`git diff -U10 "$base" <ref> -- <file>`).
3. The **full list** of changed files.
4. The repository root, the reviewed ref and the output language (`conventions.language`).

If the diffs of one category add up to more than `review.batch_line_limit` (default 1500), split by file
into more than one batch for that category.

Launch all batches **in the same response, in parallel**, with `subagent_type: devline:rule-evaluator`.

Each answer must be a JSON array. Strip a code fence or surrounding prose before concluding it does not
parse. A batch that fails or returns no valid array: the category becomes `⚠ Not evaluated (agent
error)`; continue with the others.

## 5. Inline evaluation

In the main session, for each inline rule, follow the rule body with what it needs: PR metadata,
`git log --format=%s%n%b "$base"..<ref>`, the full file list, other active PRs (`active-prs`), the
profile. A rule that depends on an unavailable source (knowledge base, service down): `⚠ Not evaluated
(<reason>)`. Never conclude "passed" without evaluating.

## 6. Finding verification

Every `error` or `warning` finding goes through the verifier before being shown. Group by file in batches
of up to ~15 findings and launch in parallel with `subagent_type: devline:finding-verifier`, mode
`review`, passing the repository root, the reviewed ref, the full file list and the output language.

- `confirmed`: kept.
- `downgraded`: kept with the suggested severity and the note.
- `discarded`: removed from the findings and listed under "Discarded on verification" with the reason.

`info` findings need no verification but are marked as unverified.

## 7. Report

```
Review of <PR #n "title" | branch X> · <source> → <target> · ref <short sha>
<N> files · <A> applicable rules of <T> · <inline> evaluated in session

FINDINGS (<e> error, <w> warning, <i> info)

[1] ❌ ERROR  <rule-id>  (high confidence, confirmed)
    <file>:<line>
    <description>
    Suggestion: <suggestion>

[2] ⚠️ WARNING ...

DISCARDED ON VERIFICATION (<d>)
    <rule-id> <file>:<line>: <reason>

NOT EVALUATED
    <category or rule>: <reason>
```

Order: severity, file, line. Continuous numbering (used to choose what to post). Labels in the user's
`language`.

If there is a work item, save the report to `reviews/<date>-<pr or branch>.md` (include the reviewed
SHA) and record it in `state.md` (History and, if there is an `error`, an item in Next steps).

## 8. Posting (PR mode only)

Ask what to post: `all`, `1,3,5`, `skip 2`, `none` (accept the equivalents in the user's language).

For each chosen finding:

1. Build the text from the `finding` template in `${CLAUDE_PLUGIN_ROOT}/templates/pr-comments.md` and
   write it to a `.md` file in the scratchpad.
2. Azure DevOps: `ado.ps1 -Action thread-new -Pr <n> -Path <file> -Line <line> -ContentFile <md>
   -AvoidDuplicate` (without `-Path` when `line` is null). GitHub: review comment on the line, or a
   general comment.
3. An individual failure does not stop the others; collect them and show them at the end, offering to
   retry only the failed ones.

If `review.post_checklist: true`, also post the `checklist` template as a general comment (Azure DevOps
with `-Status closed`), after the findings.

At the end: how many posted, failed and already existing (`duplicate`), and the PR link in Markdown.
Write blocked by the session: follow "When the write is blocked" in `platforms.md`.

## Do not

- Apply fixes: that is `/devline:pr-fix` (or the user asks explicitly afterwards).
- Post without confirmation, or vote on/approve the PR.
- Mention AI in comments if the profile forbids it.
