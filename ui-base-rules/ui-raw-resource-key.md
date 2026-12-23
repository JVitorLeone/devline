---
id: ui-raw-resource-key
title: No untranslated resource keys on screen
severity: error
category: ui-messages
glob: []
check: dynamic
status: active
---

## Problem

The screen shows a resource key (`BATCH_SCREEN_TITLE`, `form.batch.title`) instead of its text: the key is
missing from the resource file, misspelled, or not deployed.

## How to detect

`ui-audit.js` → `rawKeys`. Adjust `keyPattern` in `window.__devlineOpts` to the project's key style.

## Do not flag when

The text is a real code shown on purpose (a status code, an identifier column).

## Expected pattern

Every key resolves to its text in the user's language.
