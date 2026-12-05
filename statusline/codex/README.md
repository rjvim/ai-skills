# Codex status line

Codex draws its own status line from a list of built-in items. No
script is needed.

Shows: the current folder, the branch, the model with its reasoning
level, tokens used, and the context window size, in colour.

## Install

Back up `~/.codex/config.toml`. Then, under its `[tui]` table, set these
two keys and keep every other key in that table:

```toml
[tui]
status_line = ["current-dir", "git-branch", "model-with-reasoning", "used-tokens", "context-window-size"]
status_line_use_colors = true
```

If the file has no `[tui]` table, add one. If it has one already, add
the keys inside it; a second `[tui]` header makes the file invalid.

Tested with codex-cli 0.165.0.

## Check

```sh
grep -A3 '^\[tui\]' ~/.codex/config.toml
```

Then start a new Codex session; the line shows at the bottom.
