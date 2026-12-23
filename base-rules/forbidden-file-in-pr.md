---
id: forbidden-file-in-pr
title: Local, generated or sensitive file in the PR
severity: error
category: security
glob: []
status: active
---

## Problem

The PR includes a file that should not be versioned: local configuration, secret, build output, large
binary, log.

## How to detect

In the full list of PR files (`git -c core.quotepath=false diff --name-status`):

- Paths matching the profile's `security.never_read` or `security.local_only_files`. **Do not open the
  content**: the name is enough.
- `bin/`, `obj/`, `node_modules/`, `dist/`, `*.log`, `*.user`, `.vs/`, `.idea/`.
- New binary above 1 MB (`git diff --stat` / `git cat-file -s`).
- A file ignored by `.gitignore` but force-added.

## Do not flag when

- The configuration file is a template without values (`*.example`, `*.template`, an `appsettings.json`
  without secrets that the project versions on purpose).

## Expected pattern

Remove it from the PR. If it is a secret, also handle it under `secret-in-code`.
