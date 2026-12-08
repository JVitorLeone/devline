## {{Context}}

{{work_item_id_with_link}} · {{spec_title}}

{{one_or_two_sentences_on_the_problem_or_goal}}

## {{What changed}}

{{by_functional_area_not_by_file}}
- **{{area}}:** {{what_changed_and_why}}

## {{Decisions}}

{{only_decisions_a_reviewer_needs; drop_the_section_if_none}}
- {{D-xx}}: {{decision}} ({{origin}})

## {{How to test}}

1. {{step}}
2. {{expected_result}}

## {{Evidence}}

- {{Tests}}: {{passed}} passed, {{failed}} failed, {{skipped}} skipped ({{filter_or_suite}})
- {{E2E_screenshots_or_measurements_if_any}}

## {{Risks and open items}}

{{what_was_not_done_or_not_verified; "None" if nothing}}

<!--
Filling rules (this comment does not go into the PR):
- Write everything, including the section headings in {{double braces}}, in the profile's
  conventions.language. No AI attribution if conventions.ai_attribution = forbidden.
- Respect conventions.pr_description_limit. To fit: summarize "What changed" by area, drop minor
  decisions, never drop "Risks and open items".
- No file list (the PR already shows it). No Obsidian or local machine paths.
- Empty sections are removed, except "Risks and open items".
-->
