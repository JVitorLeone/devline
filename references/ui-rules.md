# UI rules

UI rules vary per project. They use the same file format as review rules (`rule-format.md`), with one
extra field saying how the rule is checked:

```markdown
---
id: form-label-alignment
title: Labels and fields of a form share the same left edge
severity: warning
category: ui-alignment                # ui-alignment | ui-spacing | ui-messages | ui-states | ui-components | ui-accessibility
glob: ["**/Views/**/*.cshtml"]        # view files the static pass applies it to; [] = dynamic only
check: dynamic                        # static | dynamic | both
status: active
params:                               # optional, read by the skill
  tolerance_px: 2
---

## Problem
## How to detect
## Do not flag when
## Expected pattern
```

- **`check: static`**: evaluated on the diff of view/style/script files by `devline:rule-evaluator`,
  exactly like a review rule (component used outside the standard, hardcoded text, spacing literal off the
  scale).
- **`check: dynamic`**: evaluated on the rendered screen, with `scripts/ui-audit.js` measurements,
  screenshots and the accessibility tree.
- **`check: both`**: both passes.

## Where they come from, in order

1. The profile's `ui.rules` folders (the project's own rules). They win over everything else.
2. The work item's `spec.md` and original spec: field list, order, mandatory marks, exact messages, states
   the screen must show. These are checked as rules even though they are not files.
3. `${CLAUDE_PLUGIN_ROOT}/ui-base-rules/`, only if the profile has `ui.base_rules: true`.

A project without UI rules and without `ui.base_rules` gets only the spec checks and the raw measurements,
reported as observations, not violations.

## Measurements available (`scripts/ui-audit.js`)

| Key | Meaning |
|---|---|
| `nearMissAlignment` | left edges of fields/labels that differ by more than the tolerance but less than `nearMiss` px: almost aligned, probably a mistake |
| `spacing.verticalGaps` | gaps between consecutive fields in the same column, with counts; `offScale` = gaps outside `spacing_scale` |
| `spacing.fieldHeights` | field heights with counts (mixed heights in one form are suspect) |
| `truncated` | text cut by overflow or ellipsis |
| `overlaps` | controls that overlap |
| `unlabeled` | fields without an accessible label (`placeholderOnly` = only a placeholder) |
| `focusInversions` | tab order jumping back against the visual order |
| `lowContrast` | text below WCAG contrast (4.5:1, or 3:1 for large text) |
| `fonts` | font size + family combinations in use |
| `rawKeys` | text that looks like an untranslated resource key |
| `texts` | visible texts (to compare with the spec's messages and labels) |

The result never has typed values, options of a list, row headers, or text and links of table cells
(buttons and labels inside a cell do show), and those elements show up by
id, name or placeholder; the address comes without parameters. Check text inside a table cell in the page's
accessibility tree. The tree and the screenshot do show real data.

Options go in `window.__devlineOpts` before running the script (`root`, `frame`, `tolerance`, `nearMiss`,
`scale`, `keyPattern`); fill them from the profile's `ui` block.

## Learning rules from existing screens

`/devline:ui-check --learn <screens>` measures several existing screens considered correct and proposes
project rules from what they have in common (alignment model, spacing values, button order, message
style). Proposed rules are written only after the user approves each one.
