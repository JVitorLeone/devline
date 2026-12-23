---
name: ui-check
description: Checks the UI of a work item against the spec and the project's UI rules - alignment, spacing, truncation, labels, tab order and exact messages - with a static pass over the changed views and a dynamic pass that measures the rendered screen in a browser. Can also learn UI rules from existing screens. Use when the user asks to check the screen, layout, alignment, spacing, UI/UX, messages on screen, or to compare a screen with the spec or with similar screens.
argument-hint: "[work item id] [screen name | url] [--static] [--learn <screens>]"
---

# devline: UI check

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md`,
`${CLAUDE_PLUGIN_ROOT}/references/ui-rules.md` and `${CLAUDE_PLUGIN_ROOT}/references/repo-profile.md`.

The check **reads and measures**. It does not change code unless the user asks for the fixes afterwards,
and it does not change data in the app: opening screens, tabs and pop-ups is fine; saving, deleting,
importing or any action that writes needs explicit permission each time.

A screenshot and the accessibility tree show the real data on the screen. Use made-up data, and quote in the
report only texts that match items of the spec.

**Inside a run** (called by `/devline:implement` with `run.status: active`): the questions of section 1 were
answered in `/devline:spec-plan` (profile, or "Access and data" in `plan.md`); the login is asked at the
run's single stop; saving is allowed only if `run.covers` names it. Skip the static pass when the report is already for the current commit. At the end
do not ask what to do: give the findings back and let the run go on.

## 1. Context

- Profile `ui` block. No `ui` block: ask for `base_url` and whether to use the plugin's base UI rules,
  and offer to save the answers.
- Rules: run `${CLAUDE_PLUGIN_ROOT}/scripts/filter-rules.ps1` with `-RulesDir` = (base
  `${CLAUDE_PLUGIN_ROOT}/ui-base-rules` if `ui.base_rules`) + `ui.rules`, `-FileList` = the changed
  view files (below), written with the file-writing tool, and `-ExcludeList` (`rule-format.md`).
  Static rules = `applicable` with `check` static/both; dynamic rules = `dynamic`.
- Work item (if any): `spec.md`, `analysis.md` (screens, fields, MSG-xx) and valid `decisions.md`. These
  are rules too: field list and order, labels, mandatory marks, states, messages.
- Changed views: files in the branch diff that match `ui.views`.

## 2. Static pass

Over the diff of the changed views, styles and resource files:

- Batch the static rules by category to `devline:rule-evaluator` (same input as `/devline:pr-review`). A rule
  with only `nameOnly` files is judged here, by the name.
- Messages: every MSG-xx compared **character by character** with the resource/view text the diff adds.
  Report the exact difference (`"Competencia" ≠ "Competência"`).
- Fields in the view vs. the spec's field list: missing, extra, different order, wrong label, mandatory
  mark missing.
- Verify findings against the code before reporting, as `/devline:pr-review` does.

`--static` stops here.

## 3. Dynamic pass

Needs a browser tool in the session (the app's built-in browser, Claude in Chrome, or a Playwright
server). None available: say so and report the static pass only.

1. **Reach the screen**: `ui.base_url` + the screen's route, or the menu path from the spec. If the app
   needs a login, ask the user to sign in in the browser; never type credentials. If the app shows
   screens inside an iframe, use `ui.frame`.
2. For each size in `ui.viewports` (resize the browser):
   - Screenshot.
   - Run `${CLAUDE_PLUGIN_ROOT}/scripts/ui-audit.js`: read the file and send its content to the browser's
     JavaScript tool, preceded by
     `window.__devlineOpts = { root, frame, tolerance: ui.tolerance_px, scale: ui.spacing_scale, keyPattern };`
     in the same call. It is read-only.
   - Accessibility tree / page text for labels, order and text inside table cells (not in the script's
     result).
3. Open each tab and pop-up the spec describes (read-only actions) and repeat the measurement there.
4. Messages that appear only after an action (validation, confirmation): trigger them only if the
   action does not write data (e.g. a required-field validation on an empty form); otherwise list them as
   "not checked: needs permission" and ask.
5. Evaluate each dynamic rule with its measurement. **Confirm every alignment, spacing or truncation
   finding on a zoomed screenshot** before reporting it; a measurement of a hidden element is not a
   finding.

When the project has no UI rules, report the measurements as observations (`info`), not violations, and
suggest `--learn`.

## 4. Report

Save to the work item's `reviews/ui-<date>.md`, with the SHA (or show only, without a work item):

```
UI check · <screen> · <viewport(s)> · ref <branch>@<sha>
Rules: <n> static, <n> dynamic (<project>/<base>) · spec items: <n>

| # | Severity | Rule / spec item | Where | Measured / found | Suggestion |
|---|---|---|---|---|---|
| 1 | error | MSG-04 | "Save batch" button | "Batch saved" ≠ spec "Batch saved." | add the period in Resources.resx:BATCH_SAVED |
| 2 | warning | ui-near-miss-alignment | field Period | left 117 px vs 112 px in the column | use the column class of the similar screen (Views/Batch/Index.cshtml:40) |

Not checked: <items and why>
```

Point each finding to the file and line that produces it when you can find it (search the view by id,
name or resource key).

Outside a run, ask what to do: fix now (follows `/devline:implement`'s workspace rules: exact branch, build, no
commit without being told), turn into plan tasks, or leave it.

## 5. Learn rules (`--learn <screens>`)

For 2 to 5 existing screens the user considers correct:

1. Measure each with `ui-audit.js` (same viewport) and read their view files.
2. Find what they share: alignment model (labels above vs. beside), most common gaps and field heights,
   button order and placement, how messages are written (period, capitals, tone), resource key style,
   components/classes used for layout.
3. Propose project rules in the format of `ui-rules.md`, one per pattern, with the evidence (which
   screens, which values). Mark `check` static, dynamic or both.
4. Write each rule only after the user approves it, into the first folder of `ui.rules` (ask where if
   empty, and offer to add it to the profile). Suggest `spacing_scale` and `keyPattern` values for the
   profile from what was measured.

## 6. Record

With a work item: history line in `state.md` (counts by severity) and next steps.
