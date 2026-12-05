---
name: rjv-subagents-codex
description: "Mechanism: launch and route sub-agents in Codex (Luna, Terra, Astra). Codex only; in Claude Code use rjv-subagents-claude. Load rjv-delegate first for delegation policy."
---

# Codex sub-agents

**Load `rjv-delegate` first.** It owns when to delegate, splitting,
briefs, time boxes and the 2x stop, machine hygiene, parallel limits,
watching slow work, unattended runs and checking results.

Big model on this host: **Astra** or **Sol**.

## Ladders and rungs

| Job needs… | Ladder (cheap → dear) |
|---|---|
| **Repo tools** (recon, file reads, edits, commands) | Luna → Terra |
| **Self-contained text** (context fits in prompt) | Luna → Terra |

| Rung | Mechanical | Standard | Hard |
|---|---|---|---|
| Codex sub-agent | `gpt-5.6-luna`, low | `gpt-5.6-terra`, medium | `gpt-6-astra`, high |

## Time boxes

| Worker | Boxes to pick from |
|---|---|
| Codex sub-agent (Luna, Terra, Astra) | 5 · 10 · 15 min |


## Host mechanics

- **Always set the model explicitly.** Only a fresh sub-agent
  (`fork_turns` `"none"` or a number) accepts a model override; a
  full-history fork rejects it.
- **Sensitive work stays on Codex cloud models** (Terra or higher).
  Never send secrets, credentials, customer data, approval/access-control
  logic, migrations, harness edits or production-risk work below Terra.
- **Codex reviews.** The user relays them by hand (`rjv-code-review`).
  Start a review sub-agent yourself only when the user asks or the
  plan's Cast names one (`rjv-session-link`); default model is
  `gpt-6.1-sol` at low effort unless the user names another. An explicit
  user model choice takes precedence.
- **Unattended runs.** Luna first. No Astra sub-agents unless the piece is Hard.
- **Global instructions** live at `~/.codex/AGENTS.md` (prune with
  `rjv-writing-skills`).
