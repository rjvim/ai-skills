---
name: rjv-subagents-codex
description: "How-to: delegate and launch sub-agents in Codex (Luna, Terra, Astra): when to delegate, splitting, briefs, time boxes, watching slow work, checking results. Codex only; in Claude Code use rjv-subagents-claude. Inside T3 Code, start every worker with its delegate_task tool instead. Use at the start of any task with legwork. Triggers: delegate, sub-agent, fan out, which model, waiting on a build or deploy, overnight run."
---

# Codex sub-agents

**Inside T3 Code, start every worker with its `delegate_task` tool**,
also one of your own kind. You are in T3 Code when the session has that
tool. Never start a worker from the shell, through an agent's server or
with your built-in helper tool there: the user can't see or stop it.
The rules below still say what to delegate and how to brief it. Outside
T3 Code, other sessions or accounts go through `rjv-session-link`.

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

## When to delegate

The big model designs, splits, briefs, judges and integrates. Work a
cheaper worker does as well goes to the cheapest worker that clears the
bar.

| Situation | Do |
|---|---|
| 1 or 2 minutes of work, one small file, code you are about to edit | Yourself |
| Design, trade-off, unknown root cause, final verify | Yourself |
| Recon across many files, "where is X" | Delegate to a cheap repo-tool worker |
| Mechanical edits, renames, tests from a spec | Delegate |
| Summaries, classification, a draft from a spec in the prompt | Delegate, text-only ladder |
| Independent pieces of a bigger job | Delegate in parallel, in one message |
| Rule-based sweeps, migrations, version bumps | A script, not an agent |
| Waiting on a deploy, CI, a build or a remote job | Never yourself: background or watcher (see "Run and watch") |

Delegating has fixed overhead (splitting, briefing, reviewing). Below
that overhead, do it yourself.

## Split, then brief

Each piece fits one time box, names its files, commands and done
criteria, is independent or explicitly ordered, and returns a few
distilled lines (`file:line`, a diff, a verdict). A piece that does not
fit the largest box is split again before launch. Done when every
piece passes all four checks.

The worker sees only the brief:

```text
Goal:    one sentence, what done looks like
Where:   exact files, dirs and commands allowed
Know:    facts you already have, so it does not rediscover them
Do not:  what to leave alone
Return:  the shape you want back (file:line list, diff, verdict)
Budget:  10 min; at 20 min you will be stopped. Push as soon as done.
Limits:  no polling long runs; one browser job machine-wide;
         never stash; never --no-verify
```

Never put real secrets, credentials or customer data in any brief. Code
that handles them is fine; the values are not.

## Time boxes and the 2x stop

Pick the smallest box from the table above and put it in the brief.
Minutes are wall clock, launch to report. The box sizes the task; no
timer enforces it, and a worker that overruns was given too much.

At 2x its box, check the worker's real state (worktree commits, output
files), not its transcript. Work done but unshipped: stop the worker and
ship it yourself. Not done: stop it and relaunch a smaller piece. Never
let a worker run past 2x because it says it is waiting.

## Run and watch

- A worker's brief ends at "pushed". Extra verification comes after, or
  back to you.
- Long runs (probes, full suites, screenshot sweeps) are background
  commands you start. The host re-invokes you on exit. A worker never
  polls an output file or waits on a run longer than its box.
- One heavy job at a time machine-wide (one build, one browser suite).
  Reuse a running dev server. Kill servers, browsers and emulators you
  started when their job ends.
- External waits (CI, a preview deploy, a pipeline) go to a watcher on
  the cheapest rung, 5 or 10 min box. Brief it with what to watch, how
  to read state, what counts as done or failed. It returns only the URL
  or the failing log lines; you diagnose.
- Check `uptime` before a heavy job; over 16 means wait. Never start a
  dev server per worker. Cap heavy runs (tests, tsc, fallow) at two
  machine-wide with a lock wrapper, and run fallow once at merge.
- On a long multi-worker run, every 5 minutes kill your own processes
  older than 20 minutes at under 1% CPU, and orphaned headless
  browsers. Never touch other repos' processes.
- Never sit in a foreground sleep, poll loop or blocking wait. Keep
  working, or talk with the user.

## Parallel and unattended limits

- At most 5 workers at once. Past 5, run in waves.
- Unattended (overnight, user away): at most 2 at once, in waves. No
  nesting: say in every brief that the worker starts no sub-agents. Write
  the total worker count in the plan first; at the cap, finish solo. In
  the morning report the workers launched per model.

## Check what comes back

- Check it yourself: run the tests, read the diff, try a case the worker
  never saw. A cheap worker's PASS can be wrong.
- Compare the report to the acceptance items; escalate one rung only
  when something is missing.
- A cheap worker is never the gate. Review, bug-hunting and approval
  stay on the big model or an independent reviewer (`rjv-gated-build`,
  `rjv-code-review`).
- Name the model when you launch and when you report.
- Put no model provenance in artifacts: no "generated by" lines or AI
  trailers in commits, PRs, docs or code.

## Host mechanics

- **Always set the model explicitly.** Only a fresh sub-agent
  (`fork_turns` `"none"` or a number) accepts a model override; a
  full-history fork rejects it. Silent inheritance is the most common
  leak.
- **Unsure means one rung up.** A failed cheap attempt costs more than
  the saving. A sub-agent whose only job is one shell call to another
  agent (a forwarder) goes on Luna.
- **Stakes raise the floor.** Money, data, production, security, access
  control and migrations go to Terra or higher, or to Claude (Sonnet and up)
  or Gemini 4 Neon and up. Any code may go to Claude or Gemini (the user said so on
  2026-12-06).
- **Codex reviews.** The user relays them by hand (`rjv-code-review`).
  Start a review sub-agent yourself only when the user asks or the
  plan's Cast names one (`rjv-session-link`); default model is
  `gpt-6.1-sol` at low effort unless the user names another. An explicit
  user model choice takes precedence.
- **Unattended runs.** Luna first. No Astra sub-agents unless the piece is Hard.
- **Global instructions** live at `~/.codex/AGENTS.md`.
