---
id: ui-truncation-overlap
title: No truncated text or overlapping controls
severity: warning
category: ui-alignment
glob: []
check: dynamic
status: active
---

## Problem

A label, button text or grid header is cut, or two controls overlap, at one of the profile's viewports.

## How to detect

`ui-audit.js` → `truncated` and `overlaps`, at each size in `ui.viewports`. Confirm with a screenshot.

## Do not flag when

A cell truncates long data with an ellipsis and shows the full value on hover, as the similar screens do.

## Expected pattern

Widths that fit the longest expected text; responsive layout as in the similar screens.
