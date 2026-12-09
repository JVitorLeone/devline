---
id: ui-near-miss-alignment
title: Fields and labels in the same column share the same edge
severity: warning
category: ui-alignment
glob: []
check: dynamic
status: active
params:
  tolerance_px: 2
  near_miss_px: 6
---

## Problem

Elements meant to be aligned are a few pixels off: a field starts 4 px to the right of the others, a
label sits lower than its neighbors.

## How to detect

`ui-audit.js` → `nearMissAlignment` (left edges more than `tolerance` and up to `nearMiss` px apart).
Confirm on a zoomed screenshot before reporting; a hidden or collapsed element can produce a false edge.

## Do not flag when

- The offset is intentional (indented sub-field, checkbox group, different column).
- The project's UI rules define another alignment model.

## Expected pattern

Same left edge (within the tolerance) for fields and labels of the same column, using the layout
components/classes of the similar screens instead of ad-hoc margins.
