---
id: ui-field-labels
title: Every field has a label and a logical tab order
severity: warning
category: ui-accessibility
glob: []
check: dynamic
status: active
---

## Problem

A field has no associated label (only a placeholder, or a text next to it not linked to it), or the tab
order jumps against the visual order.

## How to detect

`ui-audit.js` → `unlabeled` and `focusInversions`.

## Do not flag when

The field is labeled by a grid column header or a group title that the project's components link
correctly (check the accessibility tree).

## Expected pattern

`<label for>` or `aria-label`/`aria-labelledby`; DOM order that follows the visual order; no positive
`tabindex`.
