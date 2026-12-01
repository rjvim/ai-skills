---
name: rjv-delegate
description: "How-to: delegate work so the big model is spent only on judgment. Use at the start of any task with legwork (recon, edits, logs, reviews, QA, screenshots, waiting on builds) and before launching any subagent, opencode run, local model or other session. Owns when to do it yourself, splitting, the brief, time boxes and the 2x stop, scripts over agents, parallel limits, watching slow work off the main thread, unattended runs and checking results. Triggers: delegate, subagent, fan out, which model, save tokens, time budget, waiting on a build or deploy, blocked main thread, overnight run."
---

# Delegate: spend the big model on judgment

The big model is rationed and long sessions stall on limits before they
stall on difficulty.

> **The rule.** The big model designs, splits, briefs, judges and
> integrates. Everything a cheaper worker does equally well goes to the
> cheapest worker that clears the bar. Do mundane work yourself only
> when it takes 1–2 minutes, or when reading code you are about to edit.

> **Never block the main thread.** Anything slow (a preview deploy, CI,
> a long build, a full test suite, a remote job) runs in the background
> or under a watcher on the cheapest rung (§8), while you keep working
> or talking.

## Mechanisms

- **Claude subagents**: `rjv-subagents-claude` (Haiku, Sonnet, Opus).
- **Codex subagents**: `rjv-subagents-codex` (Luna, Terra, Astra).
- **opencode**: `rjv-opencode-agents` (watched DeepSeek v4.1 Flash runs).
- **Local Ollama**: `rjv-codex-ollama-subagents` (explorer, worker, one-shot).
- **Other sessions**: `rjv-session-link` (shared thread file, dispatch).
- **Model picker and spawn hooks**: `rjv-jev-decisions`.

## 1. Do it yourself, or delegate

| Situation | Do |
|---|---|
| Mundane, 1–2 minutes of work | Yourself. |
| Reading one small file at a known path | Yourself. |
| Reading code you are about to edit | Yourself. Those bytes sit in context anyway. |
| Design, trade-off, root cause unknown, final verify | Yourself. |
| Recon across many files, "where is X" | Delegate to a cheap repo-tool worker. |
| Mechanical edits, renames, boilerplate, tests from a spec | Delegate. |
| Summaries, classification, draft-from-spec in prompt | Delegate, text-only ladder. |
| Independent pieces of a bigger job | Delegate in parallel, one message. |
| Waiting on a deploy, CI, a build or a remote job | Never yourself. Background or watch (§8). |

Delegation has fixed overhead: splitting, briefing, reviewing. Below
that overhead, do it yourself. Above it, mundane work on the big model
is waste.

## 2. Split first

Each piece must:
- fit one of its worker's time boxes (see the host mechanism skill),
- name the files, commands and done-criteria so the worker does not rediscover them,
- be independent of the others, or ordered explicitly,
- return a distilled answer (`file:line`, a diff, a verdict) of a few lines.

If a piece cannot fit its row's largest box, split again before
launching. Done when every piece passes all four checks.

## 3. Pick the worker

Split by whether the job touches the repo (repo tools vs self-contained
text), then pick the rung from your host mechanism (`rjv-subagents-claude`
or `rjv-subagents-codex`).

- **Ask Jev.** `rjv-jev-decisions` returns tier, model and time boxes.
- **Always set the model explicitly.** Silent inheritance of the parent
  model is the most common leak.
- **Unsure means one rung up.** A failed cheap attempt costs more than
  the saving.
- **Stakes raise the floor.** Money, data, production, security: at
  least the standard rung, and keep even the draft on the host's own
  cloud models.
- **Sensitive work never leaves host cloud models** (standard rung or
  higher): secrets, credentials, customer data, approval or
  access-control logic, migrations, the harness, or anything where a
  quiet mistake reaches production. No local or third-party model sees
  it. Do not run `jev-model-pick.sh` on its brief either (it sends the
  brief to TypeSafe).
- **A forwarder goes cheapest.** A subagent whose only job is one shell
  call to another agent runs on the cheapest rung.

## 4. Write the brief

The worker sees only the brief:

```text
Goal:    one sentence, what done looks like
Where:   exact files / dirs / commands allowed
Know:    facts you already have, so it does not rediscover them
Do not:  what to leave alone
Return:  the distilled shape you want back (file:line list, diff, verdict)
Budget:  10 min; at 20 min you will be stopped. Push as soon as done.
Limits:  no polling long runs; one browser job machine-wide; never stash; never --no-verify
```

## 5. Time boxes and the 2x stop

Before each launch, pick the smallest box from the worker's row in the
host mechanism skill and put it in the brief. Minutes are wall clock,
launch to report; the box sizes the task, no timer enforces it. A worker
that runs past its box was given too much or briefed poorly.

**Twice the box is the hard limit.** At 2x its box, check the worker's
real state (worktree commits, output files), not its transcript. If work
is done but unshipped, stop the worker and ship it yourself. If not
done, stop it and relaunch a smaller piece. Never let a worker run past
2x because it says it is waiting.

## 6. Agents do judgment; scripts do runs

- **Mechanical work is a script or codemod, not an agent.** Renames,
  migrations, version bumps, rule-based sweeps: run the command in the
  background and read the result.
- **Long runs belong to the orchestrator.** Probe runs, full suites,
  screenshot sweeps: start them as background commands and read output
  when the host reports exit. A worker never polls an output file and
  never waits on a run longer than its box.
- **A worker's brief ends at "pushed".** Done criteria met means commit
  and push now. Extra verification comes after or back to the
  orchestrator.
- **Machine hygiene.** One heavy job at a time (one build, one browser
  suite machine-wide). Check `uptime` first; over 16 means wait. Reuse a
  running dev server; never start one per agent. Kill servers, browsers
  and emulators you started the moment their job ends.
- **Reaper on long multi-agent runs.** Every 5 minutes kill your own
  processes (from your clones or helpers) older than 20 minutes at under
  1% CPU, and orphaned headless browsers. Never touch other repos'
  processes. Cap heavy runs (tests, tsc, fallow) at two machine-wide
  with a lock wrapper, and run fallow once at merge.

## 7. Run in parallel

Launch independent pieces in one message. While a delegated search runs,
do other work or talk with the user.

**At most 5 subagents running at once.** Past 5, run in waves: launch 5,
start the next as each reports.

## 8. Watch slow things off the main thread

This section is the one rule for watching background work.

1. **A command you started** runs in the background. The host re-invokes
   you on exit; do not poll it.
2. **Something external** (CI, Vercel/Netlify preview, pipeline) goes to
   a watcher on the cheapest rung, 5 or 10 min box. Brief: what to
   watch, how to read state, what counts as done or failed, return only
   the URL or failing log lines.
3. Carry on with independent work or answer the user while it runs.
4. When the watcher reports, you judge and diagnose; the watcher only
   reports.

Never sit in a foreground sleep, poll loop or blocking wait.

## 9. Unattended runs (overnight, away from keyboard)

- **At most 2 subagents running at once**, in waves.
- **No nesting.** A subagent never launches its own subagents; say so in
  every brief.
- **Cheap rungs only for legwork.** Follow the host skill's unattended
  rung rule.
- **A run budget.** Write the total subagent count in the plan before
  starting; hitting it means stop delegating and finish solo.
- **Morning check.** Report spend: subagents launched per model, plus
  `opencode stats --days 0 --models --cost` if opencode ran.

## 10. Check what comes back

- **You check it.** A cheap worker's PASS can be wrong. Run tests, read
  the diff, try a case the worker never saw.
- **Keep or escalate.** `rjv-jev-decisions`' `jev-verify.sh` checks a
  report against acceptance items; escalate one rung only when something
  is missing.
- **Never let a cheap worker be the gate.** Review, bug-hunting and
  approval stay on the big model or an independent reviewer
  (`rjv-gated-build`, `rjv-code-review`). An opencode round in the
  review loop is an independent reviewer; in a gated build it is the
  APPROVED gate only when the plan's Cast names it.
- **Name the model** when you launch and when you report what came back.
- **No model provenance in artifacts.** No "generated by" lines or AI
  trailers in commits, PRs, docs or code.
- **Keep instructions small.** Review or edit global instructions and
  loaded skills with `rjv-writing-skills`.
