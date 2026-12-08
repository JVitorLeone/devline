---
id: debug-leftovers
title: Leftover debugging code
severity: warning
category: hygiene
glob: ["**/*.{cs,vb,js,ts,tsx,jsx,py,java,kt,go,rb,php,cshtml,razor,html,vue}"]
status: active
---

## Problem

Debugging leftovers made it into the code: temporary logs, breakpoints, commented-out code blocks.

## How to detect

- `console.log`, `console.debug`, `debugger;`, test `alert(`, diagnostic `print(`, `Debug.WriteLine`,
  `System.Diagnostics.Debugger.Break()`, `Thread.Sleep` with no apparent reason.
- A block of 3 or more lines of commented-out code added in the diff.
- A new `TODO`/`FIXME` without a work item reference.

## Do not flag when

- The project uses that mechanism as its official log (e.g. a configured logger that writes to the
  console in a command-line app).
- The file is a test, a sample or an explicit diagnostic script.

## Expected pattern

Remove before the PR, or replace with the project's logging mechanism.
