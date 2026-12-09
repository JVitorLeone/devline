---
name: spec-analyze
description: Analyzes a specification (user story, functional spec, ticket) for a work item - scope, business rules, acceptance criteria, exact messages, references in the code, hidden prerequisites, risks and open points - and drafts the questions for the PO. Also compares a new version of the spec with the previous one. Use when the user brings a new spec or US, asks to analyze or understand a demand, map what it touches in the code, list doubts for the PO, or says the spec was updated.
argument-hint: "<spec file | work item id> [--new-version <file>]"
---

# devline: analyze a specification

Read first: `${CLAUDE_PLUGIN_ROOT}/references/principles.md`,
`${CLAUDE_PLUGIN_ROOT}/references/work-item-folder.md` and
`${CLAUDE_PLUGIN_ROOT}/references/repo-profile.md`.

This skill **does not change the repository**: it reads code and writes only to the work item folder.
Write in the user's `language`, except quotes from the spec, which stay verbatim.

## 1. Context

1. User config and repository profile (missing: suggest `/devline:setup` and stop).
2. Find the spec, by the profile's `spec_source.kind`:

   | kind | How |
   |---|---|
   | `file` | The path given; or search `spec_source.location` for files whose name contains the work item number or the words the user gave. More than one candidate: list them (name, date, size) and ask. |
   | `azure-devops-workitem` | `ado.ps1 -Action workitem -Id <n>` (description, acceptance criteria, attachments list). |
   | `github-issue` | `gh issue view <n> --json title,body,labels,comments`. |
   | `obsidian` | The note at `spec_source.location`. |

   Read `spec_source.notes`: it may say how the project's specs are structured.
3. Resolve or create the work item folder (`work-item-folder.md`). The title comes from the spec.
4. Copy the spec into `source/` unchanged (see "Source documents"). If it is too large to read whole,
   ask for a lighter export and stop.
5. If `analysis.md` already exists, this is a re-analysis: read it, `decisions.md` and
   `po-questions.md` first, and keep every existing ID.

## 2. Read the whole spec

Read it **entirely**, not a sample. Specs bury rules in tables, footnotes, mockup captions and BDD
scenarios. Build a numbered map of the sections as you go, and use the spec's own numbering in every
reference ("4.7", "Cenário 03").

Extract into `analysis.md` (template `${CLAUDE_PLUGIN_ROOT}/templates/work-item/analysis.md`):

- **Summary and scope**: in and out. Mark whether "out" was stated by the spec or inferred by you.
- **RN-xx**: one rule per row, faithful to the text. If the spec numbers its rules, keep its numbers.
  Do not merge two rules into one or "improve" their wording.
- **AC-xx**: verifiable criteria. Every BDD scenario becomes at least one AC; a rule that has no scenario
  still gets an AC if it is observable.
- **MSG-xx**: every user-facing message, **character by character** (quotes, punctuation, capitals,
  placeholders like `{0}`). These are checked verbatim later.
- **Screens and data**: screens, fields (type, mandatory, rule), states/situations, permissions,
  integrations, and every entity/table/file it reads or writes.

## 3. Find the references in the code

The analysis is only useful if it says where things are. For the current repository (at the work item's
base branch; say which ref you read):

- Read the profile's `knowledge` sources and `CLAUDE.md`.
- Search for each entity, table, screen, menu and term of the spec (`git grep -n -i`, Glob). For a large
  spec, run up to 3 `Explore` subagents in parallel, one per area (screens, data, rules/services), each
  with the list of terms and the instruction to return `path:line` and one line on what it is.
- For each reference, state what it is used for: a **similar screen to copy the pattern from**, an
  existing entity, a service to reuse, a test fixture.
- Check the profile's `recipes`: if a recipe applies (new column, new screen, data load), list it.
- **Hidden prerequisites**: anything the spec assumes exists. Check that it exists **on the base branch**
  (`git show <base>:<path>`, `git log <base> -S<term>`), not only on the current branch. A structure that
  exists only in another feature branch is a dependency between work items: name the branch.

Do not open files listed in `security.never_read`. No build, test or database access in this skill.

## 4. Open points

Look actively for:

- contradictions between sections (rule vs. scenario vs. mockup vs. message);
- undefined behavior (empty list, permission denied, concurrent edit, value at the boundary, what happens
  to existing data);
- terms used but never defined; references to "the other screen" or "as today" without saying which;
- rules that conflict with what the code does today (say what the code does, with `path:line`);
- anything that needs data or access the team may not have.

Each becomes a **Q-xx** in `po-questions.md` (template `templates/work-item/po-questions.md`) with
context quoting the spec section, options with impact, your recommendation (backed by the code or a
similar screen), and what you would assume if there is no answer. Mark **blocking** only when the plan
cannot be written without the answer.

At the end of `po-questions.md`, write the **message to send**: ready-to-paste text in the user's
language, blocking questions first, each with its options, no internal paths and no mention of AI.
The user sends it; this skill never sends anything.

Before writing a question, check `decisions.md`: if a valid decision already answers it, do not ask.

## 5. Self-check before presenting

Re-read the spec once more, section by section, against `analysis.md`:

- every section is reflected (or explicitly marked out of scope);
- every BDD scenario maps to an AC;
- every message in the spec is in the MSG table, verbatim;
- every `path:line` you cite exists at the ref you read.

Fix what you missed. Then present: summary (5 lines), counts (RN, AC, MSG, references, Q blocking /
non-blocking), the blocking questions, top risks, and where the files are.

## 6. New version of the spec (`--new-version <file>`)

1. Copy the new file to `source/` as a new version; never overwrite the previous one.
2. Compare old and new by section: added, removed, changed (quote both texts). Ignore pure formatting.
3. For each change, say what it affects: RN/AC/MSG, Q-xx it answers, D-xx it confirms or contradicts,
   plan tasks and code already written (search the branch).
4. Update `analysis.md` (keep IDs; a removed rule is marked removed, not deleted). A change that answers a
   question goes through `/devline:decisions` (suggest it with the quote ready).
5. Present the change list with impact. Implementation changes need a new plan approval.

## 7. Record

`state.md`: phase `waiting-po` if there are open blocking questions, otherwise `spec-plan`. History line
with counts. Next steps: send the questions (if any), then `/devline:spec-plan`.
