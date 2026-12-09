---
id: ui-spacing-scale
title: Spacing follows the project's scale and is consistent
severity: warning
category: ui-spacing
glob: []
check: dynamic
status: active
---

## Problem

Gaps between fields vary without reason in one form, or use values outside the project's spacing scale.

## How to detect

`ui-audit.js` → `spacing.verticalGaps`, `spacing.offScale` (only when the profile has
`ui.spacing_scale`) and `spacing.fieldHeights`. Report gaps that differ from `mostCommonGap` by more than
the tolerance inside the same group, and fields of the same type with different heights.

## Do not flag when

- The gap separates groups or sections on purpose (larger gap before a section title).
- The profile has no `spacing_scale` (then report only inconsistency, as `info`).

## Expected pattern

The same gap between consecutive fields of a group; values from the scale; spacing through the
project's layout classes, not inline styles.
