# {{ID}} - {{Validation}}

## {{Test runs}}

| {{When}} | Ref | {{Command / filter}} | {{Passed}} | {{Failed}} | {{Skipped}} | {{Note}} |
|---|---|---|---|---|---|---|
| {{baseline}} | `{{sha}}` | {{filter}} | {{n}} | {{n}} | {{n}} | {{before the first change}} |
| {{date}} | `{{sha}}` | {{filter}} | {{n}} | {{n}} | {{n}} | {{unexpected skips? which failures are pre-existing}} |

<!-- Only when mutation checks ran; otherwise remove this section. -->
## {{Mutation checks}}

| {{Item}} | {{Deliberate break}} | {{Tests that failed}} | {{Reverted (diff empty)}} |
|---|---|---|---|
| AC-03 | {{"/ 100m" → "/ 10m" in Reader.cs:42}} | {{3 of 6}} | {{yes}} |

## {{Adherence to the original spec}}

| {{Item}} | {{Verdict}} | {{Evidence}} | {{Test}} |
|---|---|---|---|
| RN-01 | met / partial / not-met / changed-by-decision (D-xx) / not-applicable / unverifiable / planned for PR n / completed in PR n | `file:line` | `TestName` |

## {{Functional (E2E)}}

| {{Scenario}} | {{Result}} | {{Evidence}} |
|---|---|---|
| {{BDD 03}} | {{ok / failed}} | {{what was observed; database check; screenshot taken in chat}} |

## {{Gaps}}

- {{item}} → {{action}}
