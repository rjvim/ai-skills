# opencode status line

opencode has no status line setting and cannot run a script for one.
What it does have is TUI plugins: a plugin module can draw into named
slots on the screen. So the opencode line is a small TUI plugin.

This guide is a build brief: the opencode agent doing the setup writes
the plugin, installs it, and adds it to this folder.

## What the line shows

The same facts as the Claude Code line, in this order:

```
acme/web · main · clean     ctx ███░░░░░░░ 34%  5h 12%  week 4%  Claude Opus 5.5
```

- Folder and its parent, branch, `clean` (green) or `dirty` (yellow).
- Context used as a 10-cell bar plus a percentage, coloured green under
  50%, yellow to 65%, orange to 80%, red above.
- `5h` and `week`: plan usage as a percentage used, same colours. Show
  each only when opencode has the number for the current provider.
  Leave it out otherwise; never guess or call a usage API with the
  user's login token.
- The model name, in magenta.

## Build it

1. Read the TUI plugin types of the opencode you are running in:
   `@opencode-ai/plugin/tui` (`dist/tui.d.ts`). Check the slot names
   there; on plugin 1.14 they include `session_prompt_right`,
   `sidebar_footer` and `home_footer`. Draw into `session_prompt_right`;
   if it is too narrow for the whole line, put folder, branch and state
   in `sidebar_footer` instead.
2. Read context and model from the plugin API (session messages carry
   token counts; the model's context limit comes from the provider
   list). Read branch and clean/dirty with `git` in the session's
   folder, at most once every few seconds.
3. Write the plugin as one file, `statusline/opencode/statusline.tsx`
   (or `.ts`), in the ai-skills repo. Copy it to
   `~/.config/opencode/plugins/statusline.tsx`.
4. Back up `~/.config/opencode/tui.json`, then add the plugin to its
   `plugin` array and keep every other key.
5. Start a new opencode session and check the line shows. Fix it until
   it does.
6. Update this README: replace "Build it" with install steps for the
   finished plugin, and list which numbers showed for which provider.
   Commit to main with a plain message and push.

Done when the line shows in a live opencode session, the plugin is in
this folder, and this README says how to install it.

## Remove

Take the plugin out of the `plugin` array in
`~/.config/opencode/tui.json`.
