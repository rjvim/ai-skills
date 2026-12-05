# Antigravity (agy) status line

agy runs a custom shell command for its status line and pipes the
session state as JSON (`workspace.current_dir`, `model.display_name`,
`model.effort`, `context_window.used_percentage`, `terminal_width`, and
`quota`). `quota` carries `gemini-5h` / `gemini-weekly` (or daily /
monthly windows) for Gemini models and `3p-5h` / `3p-weekly` for Claude
and GPT models, each as a `remaining_fraction`; the script picks the
active model's bucket and converts it to percentage used.

```
RJVIM/ai-skills · main · clean              ctx ███░░░░░░░ 34%  5h 8%  week 20%  Gemini 3 Pro
```

What each part means: see [../SPEC.md](../SPEC.md).

Needs `bash`, `jq` and `git`.

## Install

1. Save the script somewhere outside `~/.gemini/antigravity-cli/` (agy's
   agent permission boundary blocks the agent itself from writing inside
   `~/.gemini/antigravity-cli/`, though you can copy it anywhere from
   your own shell):

   ```sh
   mkdir -p ~/.config/statusline
   curl -fsSL https://raw.githubusercontent.com/rjvim/ai-skills/main/statusline/antigravity/statusline.sh \
     -o ~/.config/statusline/agy-statusline.sh
   chmod +x ~/.config/statusline/agy-statusline.sh
   ```

2. Activate it inside an `agy` session (which saves `statusLine` in
   `~/.gemini/antigravity-cli/settings.json` while keeping every other
   setting):

   ```
   /statusline bash "$HOME/.config/statusline/agy-statusline.sh"
   ```

   Or back up `~/.gemini/antigravity-cli/settings.json` to
   `~/.gemini/antigravity-cli/settings.json.bak.$(date +%Y%m%d)` from
   your shell and set `statusLine`:

   ```json
   "statusLine": {
     "command": "bash \"$HOME/.config/statusline/agy-statusline.sh\""
   }
   ```

3. To keep agy's own status line as well, with yours stacked under it,
   add `"stack_with_default": true` inside `statusLine`.

`/statusline delete` goes back to agy's built-in line.

## Options

| Variable | Effect |
|---|---|
| `NO_COLOR` or `TERM=dumb` | No colours (`#` and `-` for bar cells). |
| `AGY_STATUSLINE_MARGIN` | Columns to keep free at the right edge. Default 6. |
| `AGY_STATUSLINE_LOCALE` | Locale used to measure width. Default `en_US.UTF-8`. |

## Check

```sh
echo '{"workspace":{"current_dir":"'"$PWD"'"},"model":{"display_name":"Gemini 3 Pro"},"context_window":{"used_percentage":34},"quota":{"gemini-5h":{"remaining_fraction":0.92},"gemini-weekly":{"remaining_fraction":0.80}}}' \
  | COLUMNS=100 bash ~/.config/statusline/agy-statusline.sh; echo
```

agy turns the status line off after 30 failures in a row, so if it
vanishes, run the check above to see the error, then `/statusline enable`.

## Gaps

Rows of [SPEC.md](../SPEC.md) that Antigravity CLI (`agy`) cannot meet:

- **R4 (`(Thinking)` on fixed-thinking models):** `agy`'s `statusLine`
  JSON has no `thinking.enabled` boolean. It sends `model.effort`
  (`low`–`max`) only for multi-effort models, and includes `(Thinking)`
  in `model.display_name` on Claude thinking variants; fixed-thinking
  models (such as Gemini Pro/Flash without effort tiers) send neither,
  so `(Thinking)` cannot be inferred for them. Also, multi-effort Gemini
  models bake the tier into `model.display_name` (for example
  `Gemini 4 Argon (Medium)`), so `R4` becomes
  `Gemini 4 Argon (Medium) (Thinking)`.
- **R4 (`(Fast)`):** `agy` has no fast-mode toggle or `fast_mode` field
  in the `statusLine` JSON payload, so `(Fast)` never appears.
- **R2 / R3 (credit-only quota buckets):** Credit buckets (such as AI/G1
  credits) report `remaining_amount` without a total limit, not
  `remaining_fraction`, so percentage used cannot be computed without an
  external API call and those buckets are omitted per SPEC.md.
- **Self-install into `settings.json` from inside an `agy` agent turn:**
  `agy` enforces a hardcoded protection boundary blocking the agent from
  reading or writing `~/.gemini/antigravity-cli/settings.json` directly;
  the user applies the command by running `/statusline ...` in the TUI.
