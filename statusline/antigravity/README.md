# Antigravity (agy) status line

agy runs a custom shell command for its status line and passes it the
same JSON fields as Claude Code (`workspace.current_dir`,
`model.display_name`, `thinking`, `context_window.used_percentage`).
So it uses the Claude Code script as it is.

```
acme/web · main · clean                        ███░░░░░░░ 34%  Gemini 3 Pro
```

What each part means: see [../claude-code/README.md](../claude-code/README.md).

Needs `bash`, `jq` and `git`.

## Install

1. Copy the script into place:

   ```sh
   mkdir -p ~/.gemini/antigravity-cli
   curl -fsSL https://raw.githubusercontent.com/rjvim/ai-skills/main/statusline/claude-code/statusline.sh \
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

## Check

```sh
echo '{"workspace":{"current_dir":"'"$PWD"'"},"model":{"display_name":"Gemini"},"context_window":{"used_percentage":34}}' \
  | COLUMNS=90 bash ~/.gemini/antigravity-cli/statusline.sh; echo
```

Then start a new agy session; the line shows at the bottom. agy turns
the status line off after several failures in a row, so if it vanishes,
run the check above to see the error.

Field names were read from agy 1.5.25; the line has not yet been seen
inside a live agy session.
