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
| `/devline:pr-open` | Pre-flight checks (conflicts, slicing, conventions, review) and a PR with a standardized title and description. |
| `/devline:pr-review` | Review against the repository rules, batch evaluation, adversarial verification of findings, posting with confirmation. |
| `/devline:pr-fix` | Classifies PR threads against the current code, fixes, replies with evidence. `--check` reopens resolved threads that were not fixed. |

Internal agents: `rule-evaluator` and `finding-verifier`.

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
templates/        user config, work item state, PR description and PR comment templates
base-rules/       generic review rules (enabled by review.base_rules in the profile)
scripts/          ado.ps1 (Azure DevOps) and filter-rules.ps1 (rule globs)
```

## Roadmap

- [x] Phase 0: setup, status
- [x] Phase 3: pr-open, pr-review, pr-fix
- [ ] Phase 1: spec-analyze, decisions, spec-plan
- [ ] Phase 1: implement, validate, qa-divergences
- [ ] Phase 2: ui-check (per-project UI rules)
- [ ] Sonar as a pr-fix source
- [ ] Evals (`claude plugin eval`)

## Known limitations

- Not yet exercised end to end: writes (PR creation, thread posting) on Azure DevOps and the GitHub path.
- The hidden `<!-- devline:verified -->` marker in PR replies has not been checked for rendering on Azure
  DevOps.
