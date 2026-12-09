# Changelog

## 0.2.0

- Skills `spec-analyze`, `decisions`, `spec-plan`, `implement`, `validate`, `qa-divergences` and
  `ui-check`.
- Agent `spec-auditor` (audit against the original spec); `finding-verifier` gains a `divergence` mode.
- Work item templates in `templates/work-item/` (analysis, PO questions, decisions, spec, plan,
  validation, QA triage).
- `scripts/ui-audit.js` (read-only screen measurements) and `ui-base-rules/`.
- `filter-rules.ps1` returns the rule's `check` field and a `dynamic` list for UI rules.
- Profile: `spec_source.qa_location`, `validation` block, expanded `ui` block.
- `status` suggests the next step for every phase.

## 0.1.0

- Skills `setup`, `status`, `pr-open`, `pr-review`, `pr-fix`.
- Agents `rule-evaluator` and `finding-verifier`.
- Scripts `ado.ps1` (Azure DevOps, Windows PowerShell 5.1 compatible) and `filter-rules.ps1`.
- Generic base rules and templates for user config, work item state, PR description and PR comments.
