# Work item folder (Obsidian)

Each work item (SMS, ticket, issue) has a folder in the Obsidian vault. It is the single source of what
was analyzed, decided, approved and delivered. Chat is ephemeral; the folder is the history.

## Location

```
<obsidian.vault>/<obsidian.work_items_folder with {repo} resolved>/<ID> - <short title>/
```

- `<ID>` = `work_item.type` + number (e.g. `SMS2635739`). Without `work_item.type` in the profile, just
  the number.
- The short title comes from the spec or is asked from the user. Avoid `/ \ : * ? " < > |`.

### Finding the current work item

1. The skill argument (`SMS2635739`, `2635739` or a folder path).
2. Otherwise, the id extracted from the current branch name with `work_item.id_regex`.
3. Look in the work items folder for a folder whose name starts with `<ID>`. If there is more than one,
   ask.
4. Not found: offer to create it from `templates/state.md` (it is a local write to the vault; say where).

## Templates

`${CLAUDE_PLUGIN_ROOT}/templates/state.md` and `${CLAUDE_PLUGIN_ROOT}/templates/work-item/*.md`. Fill the
`{{...}}` placeholders, translating headings to the user's `language`; IDs, file names and the status
words skills parse (`open`, `valid`, `revoked`, `approved`, `pending`, `done`, verdicts) stay as they are.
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
  qa-divergences/    QA documents as received, triage (<name>.triage.md) and the response copy
  pr.md              generated title and description, PR links
  reviews/           reports from /devline:pr-review and /devline:pr-fix (one per run)
```

Not every work item has every file. Each skill creates only what it produces.

File names and section headings are fixed (skills parse them); the text inside is written in the user's
`language`.

## Stable IDs

| Prefix | Meaning | Created in |
|---|---|---|
| `RN-xx` | Business rule from the spec | `analysis.md` (keep the spec's own numbering when it has one) |
| `AC-xx` | Verifiable acceptance criterion | `analysis.md` / `spec.md` |
| `MSG-xx` | User-facing message, verbatim from the spec | `analysis.md` |
| `Q-xx` | Question for the PO | `po-questions.md` |
| `D-xx` | Decision taken | `decisions.md` |
| `T-xx` | Plan task | `plan.md` |
| `DIV-xx` | Divergence raised by QA | `qa-divergences/` (keep QA's numbering) |

An ID is never reused. A changed decision gets a new D with `revokes D-yy`; the old one is marked
revoked, not deleted.

## `state.md`

Front matter is read by the skills; the body is for humans:

```markdown
---
id: SMS2635739
title: BPA file
repo: Moderna.Net
phase: implementation      # analysis | waiting-po | spec-plan | implementation | validation | pr | review | fixes | qa | done
branch: features/SMS2635739
base: Inovacao-Faturamento
prs: [10393]
gates:                     # what was approved, by whom and when
  - { what: "spec and plan", when: "2026-11-16", how: "user: 'Aprovar ambos'" }
updated: 2026-12-08
---

## Now
- What is in progress, in one or two lines.

## Next steps
- [ ] ...

## History
- 2026-12-08 · pr-review · 7 findings, 2 discarded on verification (reviews/2026-12-08-pr-10393.md)
```

Every skill that acts on the work item:

1. Updates `phase` if it changed, and `updated`.
2. Appends a line to **History** (date · skill · result · file produced).
3. Adjusts **Now** and **Next steps**.
4. Records in `gates` every explicit approval received, quoting the user.

## Writing to the vault

- Through the file system, UTF-8 without BOM, LF line endings.
- Obsidian internal links (`[[decisions#D-03]]`) are welcome, not required.
- Never write a secret, connection string or credential value.
