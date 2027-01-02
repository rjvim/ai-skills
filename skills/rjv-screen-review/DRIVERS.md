# Run the measuring script with your own driver

Read this when the screen needs a flow with state (several steps before the screen shows, a run over ssh), or when the browser is not driven by agent-browser. `screen-measure.mjs` only sets the size, opens the page, runs `measure.js` and prints. `measure.js` alone needs nothing but a page to run in.

## Run `measure.js` alone

1. Drive the page into the state yourself, at the size you want (set the viewport first).
2. In the page, evaluate `window.__screenReviewOpts = { ... };` followed by the whole text of `measure.js`, and wait for the answer. It is an async function and returns a JSON string.
3. Parse the string. `empty: true` means nothing visible: not a pass, exit like `screen-measure.mjs` does (3). Otherwise every entry of `checks` has `ok`; any `ok: false` is a failing check. `looks` are LOOK lines.

The options, all optional: `primary` (selector of the main button), `title` (selector), `scrolls` (true for a page meant to scroll), `form` (selector of the block the design centres), `expect` (a phrase only the intended state shows).

Tested with agent-browser:

```sh
{ echo 'window.__screenReviewOpts = {"expect":"Enter the code"};'; cat <this skill>/scripts/measure.js; } \
  | agent-browser --session S eval --stdin --json      # the JSON string is in data.result
```

Not tested: Playwright `page.evaluate(text)` and CDP `Runtime.evaluate` with `awaitPromise` and `returnByValue`. They take the same text. If one fails, say so in the report.

## What the wrapper adds, and what you then do yourself

| The wrapper | Without it |
|---|---|
| Sets the viewport, opens `--url` | Set the size in your driver before each run. |
| `--windows`: when the page scrolls and its scrollbar takes no width (headless, overlay), measures again 15 px narrower | On the short-laptop rows, if `scrolls` is true and `scrollbarWidth` is 0, set the width to the given width minus 15 and run again. A classic scrollbar takes that width on Windows. |
| `--baseline`: compares `group.placement` and `group.centreOffset` with today's JSON at the same size; fails at a shift above 5% of the height | Run today's page the same way, keep its result, and compare those two fields. Only compare the same size. |
| Prints the table, the exit code, `--out` JSON with `findings` | Write the result JSON yourself, with the size and the state in its name. |
| Checks the size is the same as the baseline's | Check it. |

The wrapper cannot do what your driver does: fill the form, wait for the server, reach the state. Reach a state behind a sign-in with the project's own test account and its documented way to sign in on a test environment. Never ask for, read, print or write down a real person's password, code or token, and leave them out of the script, the JSON and the report. Write down in the report how your driver reached each state, and pass `expect` so the script can tell that it did.
