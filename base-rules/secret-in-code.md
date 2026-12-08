---
id: secret-in-code
title: Credential, token or connection string in versioned code
severity: error
category: security
glob: ["**/*"]
status: active
---

## Problem

An added line contains a secret: password, token, API key, PAT, connection string with user and
password, private key.

## How to detect

- Assignment to names such as `password`, `senha`, `pwd`, `secret`, `token`, `apikey`, `api_key`,
  `connectionString` with a non-empty literal value.
- Known patterns: `-----BEGIN ... PRIVATE KEY-----`, `ghp_`, `github_pat_`, `AKIA`, `xox[bp]-`,
  `Password=...;` inside a connection string.
- Long base64 assigned to a variable with a credential-like name.

## Do not flag when

- The value is an obvious placeholder (`<password>`, `***`, `changeme`, `{{token}}`, empty).
- The value comes from an environment variable, secret store or external configuration.
- It is test data documented as fake (sample document number, local test user).

## Expected pattern

Read from an environment variable, secret store or configuration file outside version control. If the
secret was already committed, it must be rotated, not just removed.
