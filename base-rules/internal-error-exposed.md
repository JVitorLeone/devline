---
id: internal-error-exposed
title: Exception message or stack trace returned to the user
severity: warning
category: security
glob: ["**/*.{cs,vb,js,ts,py,java,kt,go,rb,php}"]
status: active
---

## Problem

A `catch` returns to the client (HTTP response, JSON, screen) the exception text, the stack trace or
internal details (SQL, file path, server name).

## How to detect

- `ex.Message`, `ex.ToString()`, `e.stack`, `str(e)`, `traceback` assigned to the response body, to a
  message property returned to the front end, or to an on-screen alert.

## Do not flag when

- The exception is a domain exception created by the code itself with a friendly, translated message.
- The destination is an internal log, not the client.

## Expected pattern

Log the detail and return a generic message (or the domain message) to the user.
