# Claude Code status line

```
acme/web · main · clean                        ctx ███░░░░░░░ 34%  5h 12%  week 4%  Opus (Thinking)
```

- **Left:** the folder and its parent, the worktree name if any, the
  branch, and `clean` (green) or `dirty` (yellow).
- **Right, flush to the right edge:** a context bar, then the model
  in magenta, with `Thinking` or `Fast` when they are on.
- **Context bar colour:** green under 50%, yellow to 65%, orange to
  80%, red above. Models get worse as context grows, so red means
  compact or start a fresh session. The bar is coloured spaces, so
  Claude Code measures its width right and never cuts the model name.
- **Plan usage:** `5h` is the 5-hour limit and `week` the weekly
  limit, each as a percentage used, coloured the same way as the bar.
  Claude Code sends them only on subscription plans, and `5h` only when
  the plan has a 5-hour window, so a part with no number is left out.
- **Narrow terminal:** the right side stays whole and the start of the
  path is cut, since the repo, branch and state are the parts worth
  reading.
- **Cost per refresh:** one `jq` call and two `git` calls.

Needs `bash`, `jq` and `git`.

## Install

1. Copy the script into place:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/rjvim/ai-skills/main/statusline/claude-code/statusline.sh \
     -o ~/.claude/statusline.sh
   chmod +x ~/.claude/statusline.sh
   ```

2. Back up `~/.claude/settings.json`, then set its `statusLine` key and
   keep every other key:

   ```json
   "statusLine": {
     "type": "command",
     "command": "bash \"$HOME/.claude/statusline.sh\"",
     "padding": 0
   }
   ```

3. If you run more than one Claude profile (a second
   `CLAUDE_CONFIG_DIR`), set the same key in that profile's
   `settings.json`. All profiles can share the one script.

## Options

| Variable | Effect |
|---|---|
| `NO_COLOR` or `TERM=dumb` | No colours. |
| `CLAUDE_STATUSLINE_MARGIN` | Columns to keep free at the right edge. Default 6, because Claude Code draws the line inside padding and cuts off anything that fills the full width. |
| `CLAUDE_STATUSLINE_LOCALE` | Locale used to measure width. Default `en_US.UTF-8`. |

## Check

```sh
echo '{"workspace":{"current_dir":"'"$PWD"'"},"model":{"display_name":"Opus"},"context_window":{"used_percentage":34}}' \
  | COLUMNS=90 bash ~/.claude/statusline.sh; echo
```

It prints the line for the current folder. A new Claude Code session
shows it at the bottom of the screen.
