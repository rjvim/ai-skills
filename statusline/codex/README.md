# Codex status line

Codex draws its own status line from a list of built-in items. It
cannot run a custom script, so this folder has no script.

Shows, in colour and in this order: the current folder, the branch,
how much of the context is used, the 5-hour limit, the weekly limit,
and the model with its reasoning level. The same facts as the Claude
Code line.

A limit your plan does not have stays blank.

## Install

Back up `~/.codex/config.toml`. Then, under its `[tui]` table, set these
two keys and keep every other key in that table:

```toml
[tui]
status_line = ["current-dir", "git-branch", "context-used", "five-hour-limit", "weekly-limit", "model-with-reasoning"]
status_line_use_colors = true
```

If the file has no `[tui]` table, add one. If it has one already, add
the keys inside it; a second `[tui]` header makes the file invalid.

Item names were read from codex-cli 0.165.0. Other items it offers:
`context-remaining`, `used-tokens`, `context-window-size`,
`fast-mode`, `thread-title`, `codex-version`.

## Gaps against SPEC.md

Built-in items cannot draw the bar, right-align the right part, or use
the spec's colours and labels. On a plan with a monthly limit, Codex
shows `monthly 99% left` where the spec wants `month 1%`.

Before settling for built-ins, check whether this Codex can run a
custom command for its status line: its config has a
`status_line_provider` key. Read `codex --help`, the config docs for
your version, and the `/statusline` command in the TUI. If a command
can be set, write `statusline/codex/statusline.sh` to match SPEC.md,
install it, and replace this section with its install steps.

## Check

```sh
grep -A3 '^\[tui\]' ~/.codex/config.toml
```

Then start a new Codex session; the line shows at the bottom.
