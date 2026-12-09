# {{ID}} - {{Analysis}}

> {{source}}: `source/<file>` · {{analyzed at}} {{date}} · ref `{{branch}}@{{sha}}`

## {{Summary}}

{{Three to five sentences: who uses it, what changes for them, where in the system.}}

## {{Scope}}

**{{In scope}}**
- {{item}}

**{{Out of scope}}** ({{stated in the spec or inferred; mark which}})
- {{item}}

## {{Business rules}}

| ID | {{Rule}} | {{Spec section}} |
|---|---|---|
| RN-01 | {{rule, faithful to the spec}} | {{4.2}} |

## {{Acceptance criteria}}

| ID | {{Criterion (verifiable)}} | {{Origin}} |
|---|---|---|
| AC-01 | {{Given/When/Then or observable result}} | {{BDD scenario 03 / RN-02}} |

## {{Messages}}

{{Verbatim, character by character, as in the spec.}}

| ID | {{Text}} | {{When}} |
|---|---|---|
| MSG-01 | "{{exact text}}" | {{trigger}} |

## {{Screens and data}}

- **{{Screens}}:** {{name, location in the menu, tabs, pop-ups}}
- **{{Fields}}:** {{name, type, mandatory, rule}}
- **{{Data}}:** {{entities/tables read and written; new structures}}
- **{{Permissions}}:** {{who can do what}}
- **{{Integrations}}:** {{external systems, files, jobs}}

## {{References in the code}}

| {{What}} | {{Where}} | {{Use}} |
|---|---|---|
| {{Similar screen}} | `path/to/file:line` | {{pattern to follow}} |
| {{Entity/table}} | `path` | {{exists in base? yes/no}} |
| {{Recipe}} | `/repo-skill` | {{when it applies}} |

## {{Hidden prerequisites and dependencies}}

- {{Other work item, branch or database object this depends on; whether it exists on the base branch}}

## {{Risks}}

- {{risk}} → {{mitigation}}

## {{Open points}}

{{Summary; details in po-questions.md.}} Q-01, Q-02 ({{blocking}}); Q-03 ({{non-blocking}}).
