---
id: ui-message-verbatim
title: User-facing messages match the specification exactly
severity: error
category: ui-messages
glob: []
check: both
status: active
---

## Problem

A message, label or title shown to the user differs from the text in the specification or in the
work item's decisions: other wording, punctuation, capitalization, accents, or a placeholder filled
differently.

## How to detect

- Static: compare each MSG-xx in `analysis.md`/`spec.md` character by character with the text stored in
  the resource file or view the diff adds or changes.
- Dynamic: trigger the situation (only when it needs no data change, or with permission) and compare the
  text on screen with the MSG-xx. `ui-audit.js` returns the visible `texts`.

## Do not flag when

- A valid decision (D-xx) changed the text; cite it.
- The difference is a placeholder filled with real data (`{0}` → `11/2026`).

## Expected pattern

Same text as the spec, stored the way the project stores messages (resource key, translation file).
