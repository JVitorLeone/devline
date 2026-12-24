# {{ID}} - {{QA}}

> {{Under test}}: `{{branch}}@{{sha}}` · {{environment}}: {{name and address}} · {{test prefix}}: `{{QA TEST}}` · {{updated}}: {{date}}

## {{Now}}

- {{Authorized: date · environment · what may be created · "the user's words". Stays until the end.}}
- {{What is running, in one line.}}
- {{Waiting for: 1. log in as ...; 2. run `qa/script.sql`. Remove when nothing is pending.}}

## {{How to operate}}

- {{What would cost time to find out again. At most 15 lines, no password.}}

## {{Environment}}

| ID | {{Check}} | Status | {{Result}} |
|---|---|---|---|
| E-01 | {{the deployed version is the one under test}} | pending / ok / blocked | {{what was compared}} |

## {{Test data}}

| ID | {{What it is}} | {{In the environment}} | {{State now}} | {{How to undo}} |
|---|---|---|---|---|
| M-01 | {{open order with two items}} | {{number or id, after it is created}} | {{not created / open / closed}} | {{cancel it on the orders screen}} |

<!-- A setting or record that already existed and was changed is a row here too. -->

## {{Cases}}

| ID | {{Steps}} | {{Expected}} | {{Source}} | {{Needs}} | Status | {{Result}} |
|---|---|---|---|---|---|---|
| CT-01 | {{close M-01}} | {{"Order closed."}} | {{4.2, RN-03}} | E-01, M-01 | pending / ok / failed / blocked / known / not-applicable | {{date · what was seen · F-xx or DIV-xx}} |

## {{Failures}}

### F-01 · {{short title}} · {{open / fixed, waiting retest / fixed, retest ok (date) / closed without fix}}

- **{{Case}}:** CT-01 · **{{Priority}}:** {{high / medium / low}} · **{{Belongs to}}:** {{this work item / another feature}}
- **{{How to reproduce}}:** {{screen, test data, steps}}
- **{{Seen}}:** {{text or value}}
- **{{Expected}}:** {{with the spec section}}
- **{{Evidence}}:** {{picture, response or file:line}}
- **{{Answer and previous results}}:** {{date · text}}

## {{Divergences}}

| ID | {{The spec says}} | {{The code does}} | {{Decision cited}} | {{Situation}} |
|---|---|---|---|---|
| DIV-01 | {{quote, section}} | {{behavior, `file:line`}} | {{none / quote and where it is}} | open / to confirm / confirmed / to fix / closed |
