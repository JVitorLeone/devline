---
id: test-for-new-code
title: New logic without a test in the same PR
severity: warning
category: tests
glob: ["**/*.{cs,vb,js,ts,py,java,kt,go,rb,php}"]
status: active
---

## Problem

The diff adds business logic (new public method, rule, calculation, validation) and the PR has no test
that exercises it.

## How to detect

- New public method or function with branching (`if`, `switch`, loop, calculation) in a non-test file.
- In the **full list of files in the PR**, no matching test file (same class or module name with a test
  prefix/suffix) created or changed.

## Do not flag when

- The test exists in another file of the PR (check the full list before flagging).
- The change is interface only: DTO, direct mapping, configuration, view without logic.
- The project has no test infrastructure for that layer (say so in the report instead of flagging).

## Expected pattern

Tests for the happy path and the relevant branches, following the naming and folder pattern already used
in the repository.
