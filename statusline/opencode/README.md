# opencode status line

opencode has no status line setting and cannot run a script for one.
What it does have is TUI plugins: a plugin can claim a row of the screen.
The line is one file, `tui.tsx`, that opencode loads from its config
plugins folder.

It matches [`../SPEC.md`](../SPEC.md):

```
RJVIM/ai-skills · main · clean                ctx ██░░░░░░░░ 4%  DeepSeek V4.1 Flash 1017 (Thinking)
```

| Spec | Here |
| --- | --- |
| L1 folder | current folder and parent, `~/name` directly in home, `~/` for home, `@<worktree>` inside a linked worktree; cyan |
| L2 branch | `git rev-parse --abbrev-ref HEAD`, short hash when detached; cyan; omitted outside a git repo |
| L3 state | `git status --porcelain`, `clean` green or `dirty` yellow; omitted outside a git repo |
| R1 context | 10 cells as coloured spaces, then the rounded percent; green under 50, yellow to 65, orange to 80, red above; empty cells `#444444` |
| R2 5h, R3 week | not available; see Gaps |
| R4 model | display name in magenta, ` (Thinking)` when the selected variant reasons |
| layout | left flush left, right flush right, spaces between; narrow terminals keep the right part and cut the start of L1 with `…` |

## Install

1. Put the plugin in its own folder:

   ```sh
   mkdir -p ~/.config/opencode/plugins/statusline
   curl -fsSL https://raw.githubusercontent.com/rjvim/ai-skills/main/statusline/opencode/tui.tsx \
     -o ~/.config/opencode/plugins/statusline/tui.tsx
   ```

2. Back up `~/.config/opencode/cli.json` to `cli.json.bak.<YYYYMMDD>`.

3. Add the folder to `plugins` in `~/.config/opencode/cli.json` and keep
   every other key:

   ```json
   {
     "$schema": "https://opencode.ai/v2/cli.json",
     "plugins": [
       "/Users/you/.config/opencode/plugins/statusline"
     ]
   }
   ```

4. Open a new session. The line is the bottom row of the screen, below
   the prompt and the health bar.

There is no build step and no `npm install`: opencode resolves
`@opencode/plugin/tui`, `@opentui/core` and `solid-js` at runtime and
loads the `.tsx` directly.

## Check

```sh
opencode plugin list
```

It prints `local  /Users/you/.config/opencode/plugins/statusline`. Open a
session and the bottom row shows the line. On this machine the model name
and its last character were checked at 140 and 70 columns.

- Resize narrow: the right part stays whole and the start of the folder
  becomes `…`.
- Leave the git repo: only the folder is shown.

## Gaps

- **R2 `5h` and R3 `week` are left out.** The v2 TUI plugin context has no
  plan-usage numbers. The only source is `client.experimental.usage.limits`,
  which is a usage API; SPEC says the line must not call one. Both segments
  are omitted rather than shown as zero or a guess.
- **Placement is the bottom row.** v2 has no slot that is a separate row
  directly below the prompt: `prompt.footer` is the row with the keybinds
  and status, and a claim `after` it joins that row. The line claims the
  `app` slot, the last row of the screen.
- **`(Fast)` is never shown today.** Reasoning comes from the selected
  model variant: a non-`default` variant that declares `reasoningEffort`
  (low, high, max on OpenCode Go) renders `(Thinking)`. `(Fast)` requires a
  variant id containing `fast`; no current provider exposes one.
- **R1 is missing on home.** It needs the last assistant message; with no
  session open, the segment is omitted. Inside a session it shows after the
  first assistant reply.
- **Right margin is 0.** The line is drawn inside the TUI, which clips at
  the terminal edge; the model's last character was checked there.
- **Worktree name** is the worktree folder's name, detected with
  `git rev-parse --git-common-dir` against `--git-dir`.

## Cost

Every 3 seconds: two `git` calls (one `rev-parse`, one `status
--porcelain`), one local session-message sync, and one redraw. No external
network calls and no extra process for the session data.

## Remove

Take the folder out of the `plugins` array in
`~/.config/opencode/cli.json` and delete
`~/.config/opencode/plugins/statusline`.
