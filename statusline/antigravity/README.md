# Antigravity (agy) status line

agy runs a custom shell command for its status line and pipes the
session state as JSON (`workspace.current_dir`, `model.display_name`,
`context_window.used_percentage`, `terminal_width`, and `quota`).
`quota` carries `gemini-5h` / `gemini-weekly` for Gemini models and
`3p-5h` / `3p-weekly` for Claude and GPT models, each as a
`remaining_fraction`; the script picks the active model's bucket and
converts it to percentage used.

```
acme/web · main · clean              ctx ███░░░░░░░ 34%  5h 8%  week 20%  Gemini 3 Pro
```

What each part means: see [../claude-code/README.md](../claude-code/README.md).

Needs `bash`, `jq` and `git`.

## Install

1. Copy the script into place:

   ```sh
   mkdir -p ~/.gemini/antigravity-cli
   curl -fsSL https://raw.githubusercontent.com/rjvim/ai-skills/main/statusline/antigravity/statusline.sh \
     -o ~/.gemini/antigravity-cli/statusline.sh
   chmod +x ~/.gemini/antigravity-cli/statusline.sh
   ```

2. Back up `~/.gemini/antigravity-cli/settings.json`, then set its
   `statusLine` key and keep every other key:

   ```json
   "statusLine": {
     "command": "bash \"$HOME/.gemini/antigravity-cli/statusline.sh\""
   }
   ```

   Or type this inside an agy session, which saves the same setting:

   ```
   /statusline bash "$HOME/.gemini/antigravity-cli/statusline.sh"
   ```

3. To keep agy's own status line as well, with yours stacked under it,
   add `"stack_with_default": true` inside `statusLine`.

`/statusline delete` goes back to agy's built-in line.

## Options

| Variable | Effect |
|---|---|
| `NO_COLOR` or `TERM=dumb` | No colours. |
| `AGY_STATUSLINE_MARGIN` | Columns to keep free at the right edge. Default 6. |
| `AGY_STATUSLINE_LOCALE` | Locale used to measure width. Default `en_US.UTF-8`. |

## Check

```sh
echo '{"workspace":{"current_dir":"'"$PWD"'"},"model":{"display_name":"Gemini"},"context_window":{"used_percentage":34},"quota":{"gemini-5h":{"remaining_fraction":0.92},"gemini-weekly":{"remaining_fraction":0.80}}}' \
  | COLUMNS=100 bash ~/.gemini/antigravity-cli/statusline.sh; echo
```

Then start a new agy session; the line shows at the bottom. agy turns
the status line off after several failures in a row, so if it vanishes,
run the check above to see the error.
