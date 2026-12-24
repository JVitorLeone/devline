# Work item folder (Obsidian)

Each work item (ticket, issue) has a folder in the Obsidian vault. It is the single source of what
was analyzed, decided, approved and delivered. Chat is ephemeral; the folder is the history.

## Location

```
<obsidian.vault>/<obsidian.work_items_folder with {repo} resolved>/<ID> - <short title>/
```

- `<ID>` = `work_item.type` + number (e.g. `ABC123`). Without `work_item.type` in the profile, just
  the number.
- The short title comes from the spec or is asked from the user. Avoid `/ \ : * ? " < > |`.

### Finding the current work item

1. The skill argument (`ABC123`, `123` or a folder path).
2. Otherwise, the id extracted from the current branch name with `work_item.id_regex`.
3. Look in the work items folder for a folder whose name starts with `<ID>`. If there is more than one,
   ask.
4. Not found: offer to create it from `templates/state.md` (it is a local write to the vault; say where).

## Templates

`${CLAUDE_PLUGIN_ROOT}/templates/state.md` and `${CLAUDE_PLUGIN_ROOT}/templates/work-item/*.md`. Fill the
`{{...}}` placeholders, translating headings to the user's `language` (not those of `state.md`); IDs, file
names and the status words skills parse (`open`, `valid`, `revoked`, `approved`, `pending`, `done`,
verdicts) stay as they are.
Remove placeholders that have no content instead of leaving them.

## Source documents

- Copy every document received (spec, new spec version, QA document) into the folder **unchanged** before
  working on it, so later skills read the same text. A new version gets a new file
  (`source/<name> v2.md`); the old one stays.
- The user provides documents already without embedded images. If one is still too large to read whole
  (over ~1 MB, or a read is refused), say so and ask for a lighter export; do not try to clean it.

## Layout

```
<ID> - <title>/
  state.md           phase, branch, PRs, approved gates, next steps
  source/            original spec as received (one file per version), attachments
  analysis.md        scope, RN-xx and AC-xx, references in the code, risks
  po-questions.md    Q-xx: context, options, impact, status, answer
  decisions.md       D-xx: decision, origin, date, "revokes D-yy"
  spec.md            what: verifiable AC, out of scope, applied decisions
  plan.md            how: T-xx tasks with files, test and verification
  validation.md      AC → test → evidence matrix; test counts
  qa.md              QA run by the user: environment, test data, cases with status, failures (/devline:qa-run)
  qa/                scripts for the user to run, pictures and the return to the developer
  qa-divergences/    QA documents as received, triage (<name>.triage.md) and the response copy
  pr.md              generated title and description, PR links
  reviews/           reports from /devline:pr-review, /devline:ui-check and /devline:pr-fix (one per pass)
```

Not every work item has every file. Each skill creates only what it produces.

File names are fixed, and so are the headings and keys of `state.md` (skills parse them). Headings of the
other files and all the text follow the user's `language`.

## Stable IDs

| Prefix | Meaning | Created in |
|---|---|---|
| `RN-xx` | Business rule from the spec | `analysis.md` (keep the spec's own numbering when it has one) |
| `AC-xx` | Verifiable acceptance criterion | `analysis.md` / `spec.md` |
| `MSG-xx` | User-facing message, verbatim from the spec | `analysis.md` |
| `Q-xx` | Question for the PO | `po-questions.md` |
| `D-xx` | Decision taken | `decisions.md` |
| `T-xx` | Plan task | `plan.md` |
| `DIV-xx` | Divergence raised by QA | `qa-divergences/` (keep QA's numbering), or `qa.md` when the user is the tester |
| `E-xx` | Environment check | `qa.md` |
| `M-xx` | Test data | `qa.md` |
| `CT-xx` | Test case | `qa.md` |
| `F-xx` | Failure found on the screen | `qa.md` |

An ID is never reused. A changed decision gets a new D with `revokes D-yy`; the old one is marked
revoked, not deleted.

## `state.md`

Front matter is read by the skills; the body is for humans:

```markdown
---
id: ABC123
title: Export file
repo: Sample.Repo
tracker_id:                # id of the item on the platform, when it is not the number above
phase: implementation      # analysis | waiting-po | spec-plan | implementation | validation | pr | fixes | qa | done
branch: features/ABC123
base: main
prs: [123]
gates:                     # what was approved, by whom and when
  - { what: "spec and plan", when: "2026-11-16", how: "user: 'Approve and go to the PR'", source_check: clean }  # clean | open
  - { what: run-to-pr, pr: 1, when: "2026-11-16", how: "user: 'Approve and go to the PR'" }
updated: 2026-12-08
---

## Now
- What is in progress, in one or two lines.

## Next steps
- [ ] ...

## History
- 2026-12-08 · pr-review · 7 findings, 2 discarded on verification (reviews/2026-12-08-pr-123-abc1234.md)
```

`implement` writes the phase `implementation` when it starts; `status` writes `done`, after the user
agrees. Older notes may have `review`: read it as `pr`. `source_check` is the result of comparing the spec
and the plan with the original document (`/devline:spec-plan`); a gate without it was never compared.

### The `run` block

Exists in the front matter only while a run is on (`/devline:implement`, "Run limits"):

```yaml
run:
  status: active            # active | waiting (a question to the user is open)
  pr: 1                     # which PR of the plan
  tasks: [T-01, T-02, T-03]
  branch: features/ABC123
  base: main
  covers: [test_writes, local_app]      # what the question named, plus what the user granted at a stop
  baseline: { sha: abc1234, filter: "..." }
  never_commit: [config/local.json]     # local changes that belong to no task
  step: "review @ def5678"  # start | T-xx | validate | ui-static | review | fixes | stop | ui | pr, with the commit
  rounds: 0                 # correction rounds used, of 2
  waived: []                # checks the user told to leave out
  test_data: []             # rows created for tests, and whether they were deleted
```

One run covers one PR. When it ends (PR open, or canceled) the block is removed and **History** gets one
line, with the test rows that were not deleted, if any.

Every skill that acts on the work item:

1. Updates `phase` if it changed, and `updated`.
2. Appends a line to **History** (date · skill · result · file produced).
3. Adjusts **Now** and **Next steps**.
4. Records in `gates` every explicit approval received, quoting the user.

## Writing to the vault

- Through the file system, UTF-8 without BOM, LF line endings.
- Obsidian internal links (`[[decisions#D-03]]`) are welcome, not required.
- Never write a secret, connection string or credential value.
