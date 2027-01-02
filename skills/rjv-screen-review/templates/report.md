# Screen review: <screens reviewed>

Reviewer: <name or agent and model>. I did not build these screens.
Reviewed at: <commit or build, date>. App: <url>.
Today's page compared: <yes, pictures at <path> / no, new screen>.
Platforms and made-up customers: <each one below has its own table, for example customer A; customer B; customer with no logo; longest name; palest brand colour>.

## Verdict

<Findings to fix: N worst HIGH | No faults found | Not enough checked>

"No faults found" only when every cell below has a picture that I opened.

## Cells

One table for each platform or made-up customer. Name it on the line above.

**<platform or customer>**

| Screen / state | Phone 390x844 | Short phone 375x553 | Phone, keyboard open | Short laptop 1351x625 | Short laptop 1280x680 | Standard 1440x900 | Tall 1728x1000 |
|---|---|---|---|---|---|---|---|
| <sign-in / first paint> | ok | F2 | not checked: <why> | ok | ok | ok | ok |

`ok` = picture opened, script passed, the `--expect` phrase on the picture. `F<n>` = finding n. `not checked` = say why. A page that scrolls: the cell is the first view; the `-end` picture is named in the finding.

## Findings, worst first

### F1. <short title>
WHAT: <the wrong behaviour, plain>
WHERE: <the screen, state and size, in plain terms>
SEVERITY: LOW | MEDIUM | HIGH
HOW BIG: <count of screens, states, sizes>
REGRESSION RISK IF FIXED: <what could break>
MEASURED: <check, value, limit, for example "space under the last thing 4.0 px, limit 16 px">
PICTURE: <absolute path>
RULE: <LIMITS.md row, or the emil skill and section that holds the rule>
AGAINST TODAY: <asked for: quote, who, when | not asked for | not applicable>

## Every difference from today's page

| Difference | Asked for (quote, who, when) | Finding |
|---|---|---|

## Not checked

- <cell, state or kind of fault not covered, and why>

## Borrowed pictures

- <picture, who took it, device and version, browser, build or commit, time; or "none">

## Files

JSON: <folder>. Pictures: <folder>. Script run: <command lines>.

## Example finding (delete when copying)

### F1. The last line has 4 px under it on a phone
WHAT: On the sign-in screen at the end of the page, the legal sentence has almost no room under it and reads as cut off.
WHERE: Sign-in, error state, phone 390x844, at the end of the scroll.
SEVERITY: MEDIUM
HOW BIG: 1 screen, 3 of 5 states, both phone rows.
REGRESSION RISK IF FIXED: More bottom padding pushes the main button lower on the short phone.
MEASURED: space under the last thing 6.4 px, limit 16 px.
PICTURE: /abs/path/sign-in-error-390x844.png
RULE: LIMITS.md, "Space under the last visible thing".
AGAINST TODAY: not asked for; today's page has 40 px there.
