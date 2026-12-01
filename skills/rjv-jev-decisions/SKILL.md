---
name: rjv-jev-decisions
description: "Mechanism: call Jev (TypeSafe's System One model) via curl+jq scripts and PreToolUse hooks for closed-set decisions, routes config and decision logging. Model-pick policy lives in rjv-delegate and rjv-subagents-*; Build mode policy lives in rjv-work-plan. Triggers: use jev, typesafe, jev hook, model pick log, jev-model-pick, jev-verify, jev-ask."
---

# Jev decisions: tool, hooks, routes and log

Jev is TypeSafe's System One model: it reads a short state and answers
typed closed-set questions (`Choice`, `Noul`, `Score`) with probabilities
and confidence, generating no text (~1 s, ~$0.00002/call).

- **Setup:** `TYPESAFE_API_KEY` in env (`console.typesafe.ai/keys`),
  `curl`, `jq`. Scripts live in `scripts/`; question sets and route maps
  in `decisions/`.
- **Fail-open:** missing key or any failure exits `3`. **Exit 3 means
  "no decision", never "stop".** Fall back to manual selection in the
  owning policy skill.

## Scripts and routes

### Model picker (`scripts/jev-model-pick.sh`)

```sh
scripts/jev-model-pick.sh "<task brief>"
```

Returns JSON: `tier`, `claude`, `codex` (`model`, `reasoning_effort`),
`local_text_only`, `opencode`, `budget_boxes`, `why`, `jev`. Uses one
request (`tier`, `high_stakes`, `needs_repo`) and applies thresholds and
per-host model mappings from `decisions/routes.json` (edit `routes.json`
when plans, prices or thresholds change). When to delegate, fallback
ladders and time-box policy live in `rjv-delegate`,
`rjv-subagents-claude` and `rjv-subagents-codex`.

### Report check (`scripts/jev-verify.sh`)

```sh
echo '{"task":"...","acceptance":["..."],"report":"..."}' | scripts/jev-verify.sh
```

Runs one Noul per acceptance item; any item below `JEV_DONE_MIN`
(default `0.7`) sets `"escalate": true` with `weakest`. Reads the report
text only and runs no tests; check-and-escalate policy lives in
`rjv-delegate` §10.

### Generic runner (`scripts/jev-ask.sh`)

```sh
echo '<state json>' | scripts/jev-ask.sh decisions/<questions>.json
```

`JEV_DRY_RUN=1` prints the request without sending it. Includes
`decisions/build-mode.json` as a second-opinion scorer for
`rjv-work-plan` (which owns Build mode policy).

Rules for custom question sets: one judgment per question; put meaning
in the question text (ids are not sent); reference state fields by name;
keep state short; do arithmetic/counting/thresholds in code; a Noul
threshold does not transfer to a Choice or reworded Noul.

## PreToolUse spawn hooks

`hooks/jev-route-hook.sh` serves both Claude Code and Codex. When a
subagent spawns without an explicit model, it runs `jev-model-pick.sh`
and fills in the model (skipping forks and custom agent types). It fails
open on any error; an explicit model always wins.

Install pointing at the synced copy in `~/.agents/skills`:

- **Claude Code** (`~/.claude/settings.json`):
  `"PreToolUse": [{"matcher": "Agent|Task", "hooks": [{"type": "command", "command": "<skill>/hooks/jev-route-hook.sh", "timeout": 15}]}]`
- **Codex** (`~/.codex/config.toml`, approve in Codex app/TUI):
  ```toml
  [[hooks.PreToolUse]]
  matcher = "collaborationspawn_agent|spawn_agent"

  [[hooks.PreToolUse.hooks]]
  type = "command"
  command = "<skill>/hooks/jev-route-hook.sh"
  timeout = 15
  ```
  Codex 0.155 names the tool `collaborationspawn_agent` (`spawn_agent`
  alone never fires) and passes sub-agent messages to hooks encrypted,
  so the hook sees only the task name. For full-brief routing in Codex,
  call `jev-model-pick.sh` before `spawn_agent` (`fork_turns: "none"`)
  and pass `model` and `reasoning_effort` explicitly.

## Decision log

Every pick, skip and failure appends to
`~/.local/state/rjv-jev/model-pick.jsonl` (override with `JEV_LOG`, or
`off`). Inside Codex's sandbox the picker may not be allowed to write
the log; the hook (outside the sandbox) still logs every spawn.

```sh
scripts/jev-log-review.sh 7     # last 7 days: counts + borderline picks
```

Use borderline picks to tune `thresholds` in `decisions/routes.json`.

## Privacy

Every call sends the state to `api.typesafe.ai`. Never pass secrets,
credentials or customer data. With hooks installed, the first 2000
characters of every Claude Code subagent prompt go to TypeSafe, and the
first 500 are logged on disk.

## Evidence

Live test results and threshold notes live in [`EVIDENCE.md`](./EVIDENCE.md).
Read it before changing thresholds or high-stakes wording.
