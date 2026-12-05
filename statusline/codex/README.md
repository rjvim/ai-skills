# Codex status line

Codex CLI 0.171 and later can run a custom MCP status line behind the
`tui_extensions_statusline` experimental feature. The provider in
`statusline_provider.py` follows [`../SPEC.md`](../SPEC.md) and uses only
the thread and account snapshot Codex supplies. It makes no network calls.

## Install

From the repository root, copy the provider into Codex's home directory,
enable the feature, and register the local stdio MCP server:

```sh
cp "$HOME/.codex/config.toml" \
  "$HOME/.codex/config.toml.bak.$(date +%Y%m%d-%H%M%S)"
install -m 600 statusline/codex/statusline_provider.py \
  "$HOME/.codex/rjvim_statusline.py"
codex features enable tui_extensions_statusline
codex mcp add rjvim-statusline -- \
  python3 -u "$HOME/.codex/rjvim_statusline.py"
```

In `~/.codex/config.toml`, under `[tui]`, select the provider:

```toml
status_line_provider = { server = "rjvim-statusline", tool = "statusline" }
```

Keep the other settings in `[tui]`. Restart Codex. The provider refreshes
from the displayed thread's snapshot. The `/statusline` provider picker
can also select it; if discovery times out, use the config setting above.

## SPEC.md match

| Row | Codex data and rendering |
|---|---|
| L1 | `thread.workspace.cwd`; last two folder names, or the `~/` forms in the spec. |
| L2 | Local `git status --branch`; detached heads use the short commit hash. |
| L3 | Local porcelain status; no changes means `clean`, otherwise `dirty`. |
| R1 | `thread.usage.context.used_percentage`; ten colored background cells and rounded used percent. |
| R2 | A 300-minute window renders as `5h`; other windows use their short label and used percent. |
| R3 | A 10,080-minute window renders as `week` with used percent. |
| R4 | `thread.model.display_name`, reasoning level, and fast service tier. |

Other reported durations use short labels such as `day`, `month`, and
`year`. Values above 100% keep their full number while the bar caps at
ten filled cells. Missing fields omit the entire segment. Duplicate
windows with conflicting values are omitted rather than guessed.

The left side uses cyan folder and branch text, dim separators, and
green or yellow state text. The right side uses gray labels, green,
yellow, orange, or red usage values, a gray bar track, and magenta model
text. The root row uses `justify: between` to place the right side at the
footer edge.

The provider runs at most two local Git commands per refresh. It reads
no login tokens and calls no usage endpoint.

## Gaps

- The status-line snapshot has no terminal column count. Codex lays out
  both sides, but the provider cannot enforce the spec's right margin or
  trim the start of L1 to preserve the complete right side in a narrow
  terminal.
- Codex supplies only account windows present in its snapshot. The
  provider omits unavailable windows; it cannot produce a 5-hour or
  weekly value when the account snapshot has no matching window.
- The status-line UI accepts ANSI color names and RGB colors, but has no
  ANSI palette-index values. Named colors follow Codex's palette; orange
  and the gray track use fixed RGB equivalents.

## Check

Restart Codex and confirm the live footer against [`../SPEC.md`](../SPEC.md).
`F2` opens status-line diagnostics if the provider fails to load.
