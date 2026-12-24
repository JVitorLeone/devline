# Repository profile and user config

Two files with different roles:

| File | Scope | Contents |
|---|---|---|
| User config | Personal, applies to every repository | Obsidian vault location, credential variables, identity, language |
| Repository profile | One repository | Platform, commands, rules, conventions, spec source |

Both are YAML. They are read by the skill (the model), not by a script: scripts receive already resolved
values as parameters.

## Where they live

**User config:** `~/.claude/devline/config.yml`.

**Repository profile**, looked up in this order (the first one found wins):

1. `<repo root>/.claude/devline.yml`: versioned, shared with everyone using the repository.
2. `~/.claude/devline/repos/<repo-name>.yml`: personal, outside the repository.

`<repo-name>` is the last segment of `git remote get-url origin`, without `.git` (for Azure DevOps, the
name after `_git/`). Without a remote, the name of the root folder. All worktrees of the same repository
therefore share one profile.

To find the root: `git rev-parse --show-toplevel`.

If no profile exists, the skill stops and suggests `/devline:setup`, except `/devline:qa-run`, which says what it
uses instead. No skill improvises a profile.

## User config (`config.yml`)

```yaml
obsidian:
  vault: "D:/path/to/vault"               # folder that contains .obsidian/
  work_items_folder: "Devline/{repo}"     # relative to the vault; {repo} = repo-name
credentials:
  azure_devops_pat: ADO_PAT               # NAME of the environment variable, never its value
  github: gh                              # authenticated gh CLI (or name of a token variable)
identity:
  name: "First Last"                      # used to filter "my" threads and for blame
language: pt-BR                           # language for chat and work item notes
```

The vault is accessed **through the file system**. The Obsidian REST API is optional and not used by the
skills (the Bash tool may not reach 127.0.0.1).

## Repository profile (`devline.yml`)

```yaml
profile_version: 1
repo: Repo.Name                           # repo-name, for cross-checking

platform: azure-devops                    # azure-devops | github
branches:
  main: main                              # default branch
  common_targets: [main]                  # usual PR targets; the skill asks when there is more than one
  feature_pattern: "features/{type}{id}"  # branch naming; {type} and {id} come from work_item

work_item:
  type: ABC                               # prefix used in branch names and commit scope
  id_regex: "(?:ABC[-_]?)?(\\d{3,8})"     # extracts the id from a branch name
  tracker_lookup: id                      # id = that number is the item's id on the platform
                                          # title = the item has another id; find it by the number in its title

spec_source:                              # where specifications come from; varies per project
  kind: file                              # file | azure-devops-workitem | github-issue | obsidian
  location: "~/Downloads"                 # folder to search, when kind = file
  notes: "specs arrive as .md exported from Word, already without images"
  qa_location: "~/Downloads"              # where QA divergence documents arrive, if different

commands:
  build: "..."                            # full command, tested during setup
  test: "..."                             # default suite; accepts {filter}
  test_filter: "..."                      # how to filter by area/class, if different
  test_writes: ""                         # what the tests write and where, and whether others share it;
                                          # "none" = nothing; empty or missing = unknown: the skill asks when
                                          # neither the plan nor run.covers says it
  notes: "without VPN, database tests are reported as skipped"
  warn_on_skipped: true                   # unexpected skips invalidate the result

e2e:
  available: true
  how_to_start: "..."                     # command or reference to .claude/launch.json
  requires_permission: true               # a run asks once, in its opening question

review:
  rules: ["docs/code-review/rules"]       # rule folders in the format of rule-format.md
  base_rules: false                       # include the plugin's generic rules (base-rules/)
  batch_line_limit: 1500                  # above this, a category batch is split
  post_checklist: false                   # post a summary of every rule's result on the PR

pr_slicing:                               # file groups that cannot share a PR with other files
  - name: data-layer
    files: ["**/*.edmx", "**/Database.SQL/**"]
    may_include: ["**/Resources/*.resx"]

conventions:
  commit: conventional                    # conventional | free | "<regex>"
  pr_title: "{type}({id}): {description}"
  language: pt-BR                         # language of commits, PR text and review comments
  ai_attribution: forbidden               # forbidden | allowed
  pr_description_limit: 4000              # Azure DevOps truncates at 4000 characters

security:
  never_read: ["**/web.config", "**/app.config", "**/.env*"]
  forbidden_commands: ["sqlcmd"]
  local_only_files: ["**/web.config"]     # usually modified locally; stash only these when switching branches

validation:
  mutation_checks: false                  # true = break critical logic on purpose to prove a test catches it (slow)
  baseline_before_implement: true         # record test counts before the first change

ui:
  rules: []                               # project UI rule folders (format of ui-rules.md); empty = none
  base_rules: false                       # include the plugin's generic UI rules (ui-base-rules/)
  base_url: ""                            # where the app runs locally
  views: ["**/*.cshtml", "**/*.html", "**/*.vue", "**/*.tsx"]   # files that count as UI for the static pass
  i18n: "Resource*.resx; texts resolved by key"                  # how user-visible text is stored
  spacing_scale: []                       # allowed spacing in px, e.g. [4, 8, 12, 16, 24, 32]
  tolerance_px: 2                         # alignment tolerance
  viewports: ["1366x768", "1920x1080"]    # sizes to check
  frame: ""                               # CSS selector of the iframe that holds screens, if the app uses one

recipes:                                  # repository skills that implementation must use
  - when: "adding a column to an existing table"
    skill: repo-skill-name

knowledge:                                # where else to look for project context
  - "CLAUDE.md"
  - "docs/"
```

### Reading rules

- Missing field = "unknown". The skill asks when it needs it; it does not assume.
- `commands.*` with `{filter}`: replace with the chosen filter; with no filter, drop that part.
- Globs follow the syntax in `rule-format.md` and are matched case-insensitively.
- `never_read` and `forbidden_commands` add to whatever the repository's `CLAUDE.md` forbids; when in
  doubt, the stricter one applies.
