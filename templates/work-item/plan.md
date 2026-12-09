# {{ID}} - Plan

> {{Status}}: draft | approved ({{date}}, "{{user's words}}") · spec {{version/date}}

## {{Delivery}}

- **{{Branch}}:** `{{branch}}` {{from}} `{{base}}`
- **{{PRs}}:** {{one, or the slicing required by the profile: PR A (data layer) → PR B (implementation)}}
- **{{Test baseline}}:** {{command and filter to record before the first change}}

## {{Tasks}}

### T-01 · {{title}}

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

## {{Risks and rollback}}

- {{risk}} → {{mitigation / how to undo}}
