# {{ID}} - Plan

> {{Status}}: draft | approved ({{date}}, "{{user's words}}") · spec {{version/date}}

## {{Delivery}}

{{One line per PR; more than one only when the profile's slicing requires it.}}

- **PR 1:** `{{branch}}` {{from}} `{{base}}` · {{T-01 to T-04}}
- **{{Test baseline}}:** {{command and filter to record before the first change}}

## {{Tasks}}

### T-01 · {{title}}

- **PR:** 1
- **{{Covers}}:** AC-01, RN-02
- **{{Files}}:** `{{path}}` ({{new/changed}})
- **{{Recipe}}:** {{/repo-skill, or none}}
- **{{Test first}}:** {{test to write and see fail}}
- **{{Change}}:** {{what to implement}}
- **{{Verification}}:** {{command and expected result}}
- **{{Depends on}}:** {{T-xx or none}}
- **{{Status}}:** pending | done ({{sha}}, {{test result}}) | blocked ({{reason}})

## {{Order}}

{{T-01 → T-02 → (T-03, T-04 independent) → T-05}}

## {{Access and data}}

{{What the checks need. Made-up data only; never a password here. Remove the lines that do not apply.}}

- **{{Login}}:** {{which account the user must sign in with, and where}}
- **{{Test writes}}:** {{what the tests write, where, shared or only on this machine}}
- **{{Environment}}:** {{app address, how to start it, which database it uses, whether the generic UI rules apply}}
- **{{Test rows}}:** {{what to create, where, and how to delete it}}
- **{{Actions that save}}:** {{which screen, which button, what it writes}}
- **{{Manual checks}}:** {{what only the user can confirm}}

## {{Risks and rollback}}

- {{risk}} → {{mitigation / how to undo}}
