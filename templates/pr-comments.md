# PR comment templates

Each block below is a template. Fill it in the profile's `conventions.language`, write it to a UTF-8
`.md` file and send it through the adapter. No AI attribution when the profile forbids it.

The first line of each template is a **language-neutral marker** (emoji, severity, rule id, hidden
`devline:` tag). Future runs parse these markers: keep them exactly as shown, translate only the prose.

## finding

```
🔎 [{{SEVERITY}}] · {{rule_id}}

{{description}}

**{{Suggestion}}:**
{{suggestion}}
```

(Drop the suggestion block when empty.)

## checklist

```
## {{Code review checklist}}

{{date}} · {{n_rules}} {{rules evaluated}} · {{n_findings}} {{findings}}

| {{Rule}} | {{Severity}} | {{Result}} |
|---|---|---|
| {{id}} | {{severity}} | ✅ / ❌ {{N}} / ⏭ {{not applicable}} / ⚠ {{not evaluated: reason}} |
```

## fixed

```
✔️ {{sha_short}}: {{what_changed_in_one_sentence}}.
```

## already-fixed

```
✔️ {{sha_short}} ({{file}}:{{line}}): {{evidence_in_one_sentence}}.
```

## kept (wontFix)

```
⏸️ {{Kept as is}}: {{reason}}.

{{evidence: file:line, repository rule or work item decision D-xx}}
```

## verified (check of a resolved thread)

```
✅ {{Fix confirmed in code}} ({{sha_short}}, {{file}}:{{line}}).
<!-- devline:verified -->
```

The hidden `devline:verified` tag marks a thread that was already checked. Detection reads the raw
comment text from the API, so it works whether or not the platform renders HTML comments.

## reopened (check of a resolved thread)

```
🔄 [{{REOPENED}}]{{ · rule_id, if any}}

{{The thread was marked as resolved, but the code at}} {{sha_short}} {{still does not reflect the request.}}

**{{What is missing}}:** {{explanation with file:line}}
<!-- devline:reopened -->
```
