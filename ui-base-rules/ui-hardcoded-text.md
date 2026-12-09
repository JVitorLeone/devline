---
id: ui-hardcoded-text
title: User-facing text comes from the project's resources
severity: warning
category: ui-messages
glob: ["**/*.{cshtml,razor,html,vue,tsx,jsx,ts,js}"]
check: static
status: active
---

## Problem

A view or script added in the diff writes user-facing text directly, in a project that stores texts in
resources/translation files (profile `ui.i18n`).

## How to detect

Literal labels, titles, button texts, placeholders, tooltips or messages added in the diff, when the
neighboring code uses resource keys for the same kind of text.

## Do not flag when

- The profile has no `ui.i18n` and the similar screens also use literal text.
- The literal is not shown to users (CSS class, test id, log message, route).

## Expected pattern

A resource key, created the way the project creates them (and in every language file it keeps).
