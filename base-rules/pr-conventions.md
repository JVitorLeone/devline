---
id: pr-conventions
title: Branch, title and commits follow the profile conventions
severity: warning
category: conventions
glob: []
status: active
---

## Problem

The PR does not follow the conventions declared in the repository profile.

## How to detect

Compare with the profile (`branches.feature_pattern`, `work_item.id_regex`, `conventions.*`):

- Source branch name outside `feature_pattern` or without a work item id.
- Title outside `conventions.pr_title` / `conventions.commit`.
- PR commit messages (`git log --format=%s <base>..<source>`) outside `conventions.commit`, except merge
  commits.
- If `conventions.ai_attribution: forbidden`: AI `Co-Authored-By`, "Generated with", "Claude" or similar
  in the title, description or commit body (`git log --format=%B`). In this case the severity is `error`.

## Do not flag when

- The profile does not define the convention in question.
- Integration or hotfix branches with their own pattern documented in the profile.

## Expected pattern

What the profile defines. To fix commits already pushed, propose it to the user (rewriting history needs
a force push and agreement).
