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
  Behind a Claude apps gateway the spend limit joins them as `day`,
  `week` or `month`, whichever period it covers. Claude Code sends
  these only on subscription plans or behind that gateway, each window
  independently, and drops one once its window resets, so a part with
  no number is left out rather than shown as zero.
- **Outside a git repo:** the folder alone. No branch, no state, no
  placeholder dash.
- **Before the first reply:** no `ctx` segment. Claude Code has not
  sent a context percentage yet, and `0%` would be a guess.
- **Narrow terminal:** the right side stays whole and the start of the
  path is cut, since the repo, branch and state are the parts worth
  reading.
- **Cost per refresh:** one `jq` call and one `git` call —
  `git status --porcelain -b` answers repo, branch and clean-or-dirty
  together. A detached head costs a second call for the short hash.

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

Add `NO_COLOR=1` to read the bar as text: the cells are coloured
spaces, so stripping the escapes alone leaves ten blanks.

## Gaps against SPEC.md

- **R1 measures the auto-compact window, not the whole context
  window.** Since Claude Code v2.1.336 `context_window.used_percentage`
  is the input tokens as a share of the session's auto-compact window,
  and only of `context_window_size` when auto-compact is off. The line
  shows Claude Code's number as sent, because the thing the colour
  warns about is the compact, not the hard ceiling. On a 1M model with
  a configured `autoCompactWindow` the two differ widely — 83% of the
  compact window was 29% of the full window in testing. The full-window
  figure, if you want it instead, is
  `total_input_tokens * 100 / context_window_size`.
- **`day` and `month` exist only behind a gateway.** Claude Code has no
  daily or monthly subscription window; the only window besides
  `five_hour` and `seven_day` is `rate_limits.spend_limit`, whose
  `period` is `daily`, `weekly` or `monthly`, mapped here to the
  spec's `day`, `week` and `month`. Claude Code reads that period in a
  separate request roughly five minutes behind the percentage, so until
  it lands the window is labelled `spend`, which the spec does not
  define. Checked against synthetic payloads only — this account has no
  gateway.
- **Plan segments can vanish mid-session.** `rate_limits` arrives only
  after the first API response, and Claude Code drops a window once its
  `resets_at` passes. The spec's missing-data rule makes that correct,
  but the line does get shorter on its own.
- **Right margin is 6 columns.** Claude Code draws the line inside
  padding, so a line filling the full width loses its tail to an
  ellipsis. Six is the number at which the model name's last character
  survives; `CLAUDE_STATUSLINE_MARGIN` changes it.
