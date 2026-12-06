---
name: rjv-subagents-claude
description: "Mechanism: launch and route subagents in Claude Code (Haiku, Sonnet, Opus). Claude Code only; in Codex use rjv-subagents-codex. Load rjv-delegate first for delegation policy."
---

# Claude Code subagents

**Load `rjv-delegate` first.** It owns when to delegate, splitting,
briefs, time boxes and the 2x stop, machine hygiene, parallel limits,
watching slow work, unattended runs and checking results.

Big model on this host: **Opus** or **Fable**.

## Ladders and rungs

| Job needs… | Ladder (cheap → dear) |
|---|---|
| **Repo tools** (recon, file reads, edits, commands) | Haiku → Sonnet → Opus |
| **Self-contained text** (context fits in prompt) | Haiku → Sonnet |

| Rung | Mechanical | Standard | Hard |
|---|---|---|---|
| Claude subagent | Haiku | Sonnet | Opus |

## Time boxes

| Worker | Boxes to pick from |
|---|---|
| Claude subagent (Haiku, Sonnet, Opus) | 5 · 10 · 15 min |


## Host mechanics

- **Always set `model` explicitly** when spawning a subagent so it does
  not inherit the parent's model.
- **Money, security, access-control and migration code** goes to
  Sonnet or higher, or to Gemini 4 Neon or Carbon (rjv-delegate §3).
  Never put real secrets, credentials or customer data in any brief.
- **Codex reviews.** The user relays them by hand (`rjv-code-review`).
  Start Codex yourself only when the user asks or the plan's Cast names
  it (`rjv-session-link`); default model is `gpt-6.1-sol` at low effort
  unless the user names another.
- **Unattended runs.** No Opus subagents unless the piece is Hard.
- **Global instructions** live at `~/.claude/CLAUDE.md` (prune with
  `rjv-writing-skills`).
