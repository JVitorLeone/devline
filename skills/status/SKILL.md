---
name: status
description: Shows where a work item (SMS, ticket, issue) stands and what the next devline step is, by reading the work item folder in Obsidian; with no argument, uses the current branch's work item or lists the repository's open work items. Also creates the work item folder when it does not exist yet. Use when the user asks "where did I stop", "status of the SMS", "what's next", or starts working on a work item.
argument-hint: "[work item id | --all]"
---

# devline: status

Read `${CLAUDE_PLUGIN_ROOT}/references/work-item-folder.md` (layout, `state.md`, how to find the work
item) and `${CLAUDE_PLUGIN_ROOT}/references/repo-profile.md` (where the profile and config live).

Answer in the user's `language`.

## 1. Load context

- User config and repository profile. Missing either: stop and suggest `/devline:setup`.
- Work items folder = `obsidian.vault` + `obsidian.work_items_folder` with `{repo}` resolved.

## 2. Resolve the work item

- `--all`: list every folder in the work items folder with `phase` and `updated` from its `state.md`,
  most recent first; highlight the ones not `done`. Stop.
- With an id or no argument: follow "Finding the current work item" in `work-item-folder.md`.
- Not found: ask whether to create it. Ask for a short title (or take it from the spec source, if the
  profile says which one and it is reachable). Create the folder with
  `${CLAUDE_PLUGIN_ROOT}/templates/state.md` filled in (current branch and base, if the branch belongs to
  the work item). Show the created path.

## 3. Build the picture

Read `state.md` and list what exists in the folder. Complete it with the real state, which may have
moved outside devline:

- `git status -sb` and `git log --oneline -5` of the work item's branch (only if it is the current
  branch; do not switch branches).
- Commits ahead/behind `origin/<base>`.
- For each PR in `prs`: status, active threads and votes, through the adapter
  (`references/platforms.md`). Read only.

If the real state differs from `state.md` (PR merged, new commits, different branch), say so and offer
to update `state.md`.

## 4. Answer

Short format:

```
SMS2635739 - BPA file · phase: review · updated 2026-12-07
Branch features/SMS2635739 (2 ahead of origin/Inovacao-Faturamento, clean)
PR 10393: active · 4 active threads · 1 approval

Now: <"Now" line from state.md>
Next step: <first open item in "Next steps", or what the phase suggests>
```

Suggested next step by phase:

| Phase | Suggestion |
|---|---|
| `implementation` with work done | `/devline:pr-review` (local), then `/devline:pr-open` |
| `pr` / `review` with active threads | `/devline:pr-fix <pr>` |
| `review` without active threads | `/devline:pr-fix <pr> --check` or wait for reviewers |
| other phases | whatever is in "Next steps"; the analysis, spec, implementation, validation and UI skills do not exist yet in this plugin version |

Do not run the next skill on your own: suggest it and wait.
