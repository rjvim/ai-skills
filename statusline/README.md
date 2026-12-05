# Status line setup for AI CLIs

One status line, the same facts in every agent CLI: where you are, which
branch, whether it is clean, which model, and how full the context is.

```
acme/web · main · clean                        ctx ███░░░░░░░ 34%  5h 12%  week 4%  Opus (Thinking)
```

## Set it up with one prompt

Paste this into the agent you want to set up:

```
Set up my status line from github.com/rjvim/ai-skills/tree/main/statusline.
Read the README there, follow the guide for the CLI you are running in, and show me the result.
```

The agent reads the guide below that matches its CLI, applies it,
backs up any setting it replaces, and shows you the line.

## Guides

| CLI | Guide | How |
|---|---|---|
| Claude Code | [claude-code/README.md](./claude-code/README.md) | A bash script, `statusline.sh`, reads the session JSON and draws the line. |
| OpenAI Codex | [codex/README.md](./codex/README.md) | Built-in status line items, set in `~/.codex/config.toml`. |
| Antigravity (agy) | [antigravity/README.md](./antigravity/README.md) | A bash script, `statusline.sh`, run by agy's custom status line command. |
| opencode | [opencode/README.md](./opencode/README.md) | No status line setting, so the agent builds a small TUI plugin from a brief. |

## Steps for the agent doing the setup

1. Work out which CLI you are running in. Open only that CLI's guide.
2. Back up the config file before you change it: copy it to
   `<file>.bak.<YYYYMMDD>`.
3. Keep every other setting in the file as it is. Change only the
   status line.
4. Run the check at the end of the guide and show the user its output.

Done when the check prints the status line and the user can see the
backup path.
