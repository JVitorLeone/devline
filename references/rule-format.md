# Review rule format

One rule per `.md` file, with YAML front matter. It is the same format already used in
`docs/code-review/rules/` by repositories that adopted this pattern; extra fields are ignored.

```markdown
---
id: business-class-test-coverage        # required, unique, kebab-case
title: New public methods have tests    # required
severity: warning                       # error | warning | info
category: tests                         # groups rules into the same evaluation batch
glob: ["**/App.Core/**/*.cs"]           # files the rule applies to; [] = whole-PR rule
status: active                          # active | deprecated (deprecated is ignored)
evaluation: batch                       # batch (default) | inline
---

## Problem
## Why it matters
## How to detect
## Do not flag when
## Expected pattern
```

Section headings may be in any language; the evaluator reads the whole body. Headings in other
languages with the same meaning ("Como detectar", "Não apontar quando") work the same way.

## Fields

- **`glob`**: string or list. Syntax:
  - `**` any sequence of folders, `*` anything without `/`, `?` one character, `{a,b}` alternatives.
  - A pattern without `/` matches the file name in any folder (`*.cs` = `**/*.cs`).
  - Matching is case-insensitive and uses `/` as separator.
  - `[]`, missing or empty: a **PR-level** rule (branch name, title, commits, set of files). Evaluated by
    the main session, not by a batch.
- **`evaluation: inline`**: the rule needs something a batch evaluator does not have (other PRs, a tool,
  an external knowledge base, every file in the PR). The main session evaluates it following the rule
  body. PR-level rules are always inline.
- **`severity`**:
  - `error`: blocking. Delivered code must not violate it.
  - `warning`: recurring pattern that affects correctness or maintainability.
  - `info`: suggestion.

## Body sections that matter most

- **How to detect**: the concrete pattern. A finding that matches it exactly has high confidence.
- **Do not flag when**: exceptions. A finding that falls here is not reported.

## Where rules live

- Folders listed in the profile's `review.rules` (relative to the repository root).
- If `review.base_rules: true`, also `${CLAUDE_PLUGIN_ROOT}/base-rules/` (the plugin's generic rules).
  A repository rule with the same `id` replaces the base rule.

## Filtering

The script, not the model, decides which files match which rule:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_PLUGIN_ROOT}/scripts/filter-rules.ps1" `
  -RulesDir "<base-rules folder>","docs/code-review/rules" -FileList "<file with one path per line>"
```

Output: JSON with `applicable` (rule + matching files + evaluation mode), `prLevel` (rules without glob),
`notApplicable` (ids with no matching file), `dynamic` (UI rules with `check: dynamic | both`, whatever
their glob; see `ui-rules.md`) and `invalid` (files without valid front matter).
When the same id exists in more than one folder, the folder listed **last** wins.
