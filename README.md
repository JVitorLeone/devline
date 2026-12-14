# devline

A Claude Code plugin with a development pipeline that works in any repository.

**The skill holds the process; the repository holds the rules.** Nothing here names a project, table or
framework: commands, review rules, conventions and spec source come from a per-repository profile. Each
work item's history lives in an Obsidian folder.

Instructions are in English; what the plugin writes follows your settings: chat and notes in your
`language`, commits, PR text and review comments in the repository's `conventions.language`.

## Skills

| Command | What it does |
|---|---|
| `/devline:setup` | Creates the personal config (Obsidian vault, credentials, language) and the repository profile. `--check` verifies an existing profile. |
| `/devline:status` | Where the work item stands and what comes next. Creates the work item folder. `--all` lists the repository's work items. |
| `/devline:spec-analyze` | Reads the whole spec: scope, RN/AC, exact messages, references in the code, hidden prerequisites, risks, questions for the PO with a ready-to-send message. `--new-version` compares spec versions. |
| `/devline:decisions` | Records PO/QA/dev decisions with the verbatim quote and what they revoke, and shows the impact on spec, plan and code. `--list` shows what is in force. |
| `/devline:spec-plan` | Spec (verifiable AC) and plan (tasks with files, test first, recipes, PR slicing), and records the approval. |
| `/devline:implement` | Implements approved tasks: test first, recipes, rules, build and tests per task; stops at deviations; commits only when told. |
| `/devline:validate` | Test counts vs. baseline (skips included), mutation checks, independent audit against the original spec, E2E with permission. |
| `/devline:qa-divergences` | Triages a QA document (bug, already fixed, spec supports the code, spec silent, needs decision), plans fixes and writes the response for QA. |
| `/devline:ui-check` | Static pass on changed views and dynamic measurement of the rendered screen (alignment, spacing, truncation, labels, exact messages). `--learn` proposes UI rules from existing screens. |
| `/devline:pr-open` | Pre-flight checks (conflicts, slicing, conventions, review) and a PR with a standardized title and description. |
| `/devline:pr-review` | Review against the repository rules, batch evaluation, adversarial verification of findings, posting with confirmation. |
| `/devline:pr-fix` | Classifies PR threads against the current code, fixes, replies with evidence. `--check` reopens resolved threads that were not fixed. |

Internal agents: `rule-evaluator`, `finding-verifier` and `spec-auditor`.

### Flow

```
spec-analyze → (PO) → decisions → spec-plan → [approve] → [start] implement → validate → ui-check
   → pr-review → pr-open → pr-fix → (QA) qa-divergences → implement → ... → done
```

`/devline:status` says where you are and which step comes next. Every step that writes code, commits,
pushes, posts or touches a database asks first.

## Install

```bash
# 1. Register the marketplace (private repository: your local git must have access)
claude plugin marketplace add <owner>/devline

# 2. Install
claude plugin install devline@devline-marketplace
```

To work on the plugin without installing it: `claude --plugin-dir <path to this repository>`.

Then, in each repository: `/devline:setup`.

## Requirements

- The `superpowers` plugin from the official marketplace (`claude-plugins-official`). It is a declared
  dependency: installing devline installs and enables it. devline uses only its TDD, debugging,
  verification and code-review-reception skills, and its own flow takes precedence.
- Windows PowerShell 5.1 or PowerShell 7 (scripts in `scripts/`).
- Azure DevOps: a PAT in an environment variable (default `ADO_PAT`) with Code (Read & Write), Pull
  Request Threads (Read & Write) and Work Items (Read).
- GitHub: authenticated `gh`.
- Obsidian: only the vault folder on disk (the REST API is not needed).

## Layout

```
.claude-plugin/   plugin.json and marketplace.json
skills/           one folder per skill (SKILL.md)
agents/           subagents used by the skills
references/       shared documents: principles, profile, work item folder, rules, platforms
templates/        user config, work item files (templates/work-item/), PR description and PR comments
base-rules/       generic review rules (enabled by review.base_rules in the profile)
ui-base-rules/    generic UI rules (enabled by ui.base_rules in the profile)
scripts/          ado.ps1 (Azure DevOps), filter-rules.ps1 (rule globs), ui-audit.js (screen measurements)
```

Specs and QA documents are read as you provide them (Markdown or text, without embedded images).

## Roadmap

- [x] Phase 0: setup, status
- [x] Phase 1: spec-analyze, decisions, spec-plan, implement, validate, qa-divergences
- [x] Phase 2: ui-check (per-project UI rules)
- [x] Phase 3: pr-open, pr-review, pr-fix
- [ ] Sonar as a pr-fix source
- [ ] Evals (`claude plugin eval`)

## Known limitations

- Not yet exercised end to end: writes (PR creation, thread posting) on Azure DevOps and the GitHub path.
- Phase 1 and 2 skills are new in 0.2.0 and have not run on a real work item yet.
- `ui-check`'s dynamic pass needs a browser tool in the session; measurements were tested only on a
  plain HTML form.
- The hidden `<!-- devline:verified -->` marker in PR replies has not been checked for rendering on Azure
  DevOps.
