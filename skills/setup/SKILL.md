---
name: setup
description: Sets up devline for the user and for the current repository. Detects the platform (Azure DevOps or GitHub), stack, build and test commands, review rules folder, commit and PR conventions, sensitive files and the repository's own skills, then writes the repository profile and the personal config (Obsidian vault, credential variables). Use the first time devline runs in a repository, when another devline skill reports a missing profile, or with --check to verify an existing profile.
argument-hint: "[--check]"
---

# devline: setup

First read `${CLAUDE_PLUGIN_ROOT}/references/principles.md` and
`${CLAUDE_PLUGIN_ROOT}/references/repo-profile.md`. The schema and the lookup order of both files are
there; this skill only describes how to fill them in.

Talk to the user in their `language` (user config; if it does not exist yet, the language they are
writing in).

## `--check` mode

With an existing profile: check that every path exists, that `git remote` matches `platform`, that the
rule folders contain valid rules (`filter-rules.ps1` with an empty list: `invalid` must be empty) and
that the Obsidian vault exists. Name the fields a newer version added and the profile lacks
(`commands.test_writes`, `work_item.tracker_lookup`). Build/test commands run only if the user asks. Report what is out of date
and propose the fix. Do not write without approval.

## Step 1: user config

If `~/.claude/devline/config.yml` does not exist:

1. **Obsidian vault.** Look for folders containing `.obsidian/` (up to 3 levels) under `~/Documents`, `~`
   and the root of local drives. Show the ones found, with their top-level folders, and ask which one to
   use. Ask for the work items folder inside the vault, suggesting `Devline/{repo}`.
2. **Credentials.** Only the environment variable names. For Azure DevOps, check whether `ADO_PAT` exists
   at User or Process level (without printing the value). For GitHub, `gh auth status`.
3. **Identity.** Name as shown on the platform. On Azure DevOps, `ado.ps1 -Action me` returns the PAT
   owner's name: offer it.
4. **Language** for chat and notes.
5. Show the final YAML (template in `${CLAUDE_PLUGIN_ROOT}/templates/user-config.yml`) and write it after
   the "yes".

## Step 2: detect the repository

Run from `git rev-parse --show-toplevel`. Collect, without changing anything:

| Item | How to detect |
|---|---|
| Name and platform | `git remote get-url origin` (`dev.azure.com`/`visualstudio.com` = azure-devops; `github.com` = github) |
| Main branch | `git symbolic-ref refs/remotes/origin/HEAD`; common targets from recent PRs (`ado.ps1 -Action active-prs` or `gh pr list`) |
| Branch and work item pattern | `git branch -r --sort=-committerdate \| head -50`: dominant pattern and id regex |
| Number on the platform | is the number in branch names the id of the item there? Try `workitem` with one; if not, `workitem-find` with the same number: found by title → `work_item.tracker_lookup: title`, otherwise `id` |
| Commit convention | `git log --no-merges --format=%s -100`: share of `type(scope): ...` |
| Language of commits and PRs | the same log and recent PR titles |
| AI attribution | `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md`: look for a ban on Co-Authored-By / AI mentions |
| Stack | `*.sln`, `*.csproj` (`<Project Sdk=` = SDK-style), `package.json`, `pom.xml`, `build.gradle`, `go.mod`, `pyproject.toml` |
| Build and test | `CLAUDE.md`, `README`, `package.json` scripts, pipelines (`azure-pipelines*.yml`, `.github/workflows`), `.claude/launch.json`, and the project's memory if any |
| What the tests write | `commands.test_writes`: test configuration and base classes (by name; never open a sensitive file), `notes`, `CLAUDE.md`. Propose a sentence (what, where, shared or only on this machine; `none` if nothing) and ask |
| Review rules | folders with `.md` files whose front matter has `id`, `severity` and `glob` (`docs/code-review/rules` is common) |
| UI | rules: `docs/ui*`, `design-system`, style guides cited in `CLAUDE.md`; views: extensions of the view files in the repo (`ui.views`); i18n: resource/translation files (`*.resx`, `locales/`, `i18n/`); local URL and iframe: `.claude/launch.json`, `CLAUDE.md`. Ask whether to enable `ui.base_rules` |
| E2E | `.claude/launch.json`, E2E projects (Playwright, Cypress, Selenium), `CLAUDE.md`. Whether running it needs permission (default yes) |
| PR slicing | `CLAUDE.md` rules like "X goes in a separate PR" |
| Sensitive files | `web.config`, `app.config`, `appsettings.*.json`, `.env*`, `*.pfx`, `*.pem`; bans in `CLAUDE.md` |
| Forbidden commands | explicit bans in `CLAUDE.md` |
| Recipes | the repository's `.claude/skills/*/SKILL.md`: name + description |
| Spec source | ask: file (where), Azure DevOps work item, GitHub issue or Obsidian note; how the specs are structured (`notes`); where QA documents arrive (`qa_location`). Varies per project |
| Validation | `baseline_before_implement` defaults to true and `validation.mutation_checks` to false; mention that mutation costs a build and a test run each |

Never open sensitive files to detect anything: the name is enough.

## Step 3: validate commands

For `commands.build` and `commands.test`, propose the command and ask whether it may run once to validate
(state the expected duration; run in the background if it exceeds 2 minutes). Record what you learn in
`notes` (e.g. "without VPN, database tests are skipped"). If the user declines, write the command marked
`# not validated`.

## Step 4: choose where to write the profile

Ask:

- **Personal** (`~/.claude/devline/repos/<repo>.yml`): default. Does not touch the repository.
- **Versioned** (`<repo>/.claude/devline.yml`): shared with the team. Do not commit unless asked.

## Step 5: review and write

Show the full YAML, with a short comment on each detected value saying where it came from
(`# from CLAUDE.md`, `# 87/100 commits`). Undetected items are left out, not guessed. Write after the
"yes" and show the path.

## Step 6: next steps

Suggest, depending on what exists:

- No review rules folder: enable `review.base_rules: true` and, later, extract rules from `CLAUDE.md`
  into a folder of their own (offer to do it, one rule per file, in the format of
  `${CLAUDE_PLUGIN_ROOT}/references/rule-format.md`).
- No UI rules: `/devline:ui-check --learn <2-5 screens considered correct>` to propose them.
- `/devline:status` to see or create the work item for the current branch, or
  `/devline:spec-analyze <spec>` to start a new one.
