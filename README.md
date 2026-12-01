# ai-skills

Agent skills following the open [Agent Skills](https://agentskills.io)
standard (`SKILL.md`) — usable with Claude Code, OpenAI Codex, Cursor,
and any agent that reads the format.

## Install

With the [skills CLI](https://skills.sh) — pick your agents:

```sh
# Claude Code + Codex, globally
npx skills@latest add rjvim/ai-skills -g -a claude-code -a codex

# or interactively (detects installed agents)
npx skills@latest add rjvim/ai-skills
```

Or as a Claude Code plugin:

```
/plugin marketplace add rjvim/ai-skills
/plugin install ai-skills@ai-skills
```

Or manually: copy `skills/<name>/` into `~/.claude/skills/` (Claude
Code), `~/.codex/skills/` (Codex), or your agent's skills directory.

## Skills

| Skill | What it does |
|---|---|
| [`rjv-work-plan`](./skills/rjv-work-plan/SKILL.md) | Branch-scoped working memory: one committed `.plans/<branch>.md` per non-trivial branch is the plan (a `simple` branch gets none) — what we're doing, where we stopped, how to resume. Deterministic resume via `git branch → plan → RESUME HERE` block (no RESUME.md — git branches are the index), reconcile-on-open, ~400-line ceiling, real-time promotion of settled facts to `_docs/`, no AI-generated signatures. Classifies `Build mode` (`simple` / `spec-driven` / `gated + spec-driven`) at creation and every reconcile, which decides whether the other two skills load. Plans are never deleted — on merge they archive to `.plans/shipped/` with a true status (`shipped → maintenance → closed`) and dates, giving a readable delivery timeline. The always-on backbone. |
| [`rjv-verify`](./skills/rjv-verify/SKILL.md) | How a change proves it works, phase by phase: pick the proof before code, run the change through the repo's verify skill, stop after three failed fix rounds, never retry or sleep a flaky test, cheap checks before a commit with a plain "Verified by" sentence in the body, one reviewer reading its rules from the base branch, and turning a missed bug into a rule. Points to the three skills below. From the Claude Code team's verification post (2026-11-16). |
| [`rjv-test-types`](./skills/rjv-test-types/SKILL.md) | Which test proves a change: a decision tree between end-to-end flows, property tests (round trip, invariant, idempotency, equivalence) and differential tests against the old system, with how to keep each from being fooled. |
| [`rjv-verify-skill`](./skills/rjv-verify-skill/SKILL.md) | Write or harden a repo's own `verify` skill: boot, drive, feature map, inspect, teardown. Done when a fresh session runs it cold three times in a row under five minutes each. |
| [`rjv-diff-checklist`](./skills/rjv-diff-checklist/SKILL.md) | A `REVIEW.md` checklist whose items fire on triggers readable from a diff, read from the base branch, findings tagged Important, Nit or Pre-existing. How an escaped bug earns an item, pruning every three months, and an eval that measures the reviewer on past reverts against a clean control set. |
| [`rjv-laravel-hooks`](./skills/rjv-laravel-hooks/SKILL.md) | A Laravel pre-push hook under 60 seconds: a guard that fails when a push edits the checks that judge it (protected paths read from the base branch, any stack), a database-reset guard, Pint, PHPStan, ratchets and the touched Pest files. Runs on macOS bash 3.2, plus the CI line that runs the guard against the target branch. |
| [`rjv-fast-code`](./skills/rjv-fast-code/SKILL.md) | Typed as `/rjv-fast-code` (agents skip it on small fixes, so it is user-invoked). The fast lane for a small, concrete change (one component, bug, visual fix, config or doc): scope in one line, one worker started now, fix at the source library, smoke checks only, ship directly where the repo allows it, then look at the live result once before saying done. Four test tiers with only smoke in the fast lane, one heavy job at a time, and the 2026-11-16 failures it exists to stop. `rjv-work-plan`'s `simple` mode made concrete. |
| [`rjv-spec-driven`](./skills/rjv-spec-driven/SKILL.md) | The durable-truth layer on top of `rjv-work-plan` — mandatory for any branch classified `spec-driven` or `gated + spec-driven`, not a judgement call. Authors a Requirements & Acceptance-Criteria spec that drives the build and doubles as source-of-truth via per-item **test-backed status** (`Met`/`GAP`, derived from the suite by criterion ID). Owns the glossary (`CONTEXT.md`) and immutable-after-first-commit decision records (ADRs) with bundled format files, plus a two-axis (Spec + Standards) diff review and a `check_spec_coverage.py` mapping check. Steals from mattpocock/skills, stripped of issue-tracker coupling. |
| [`rjv-gated-build`](./skills/rjv-gated-build/SKILL.md) | Adversarial multi-agent construction for long, high-stakes builds — an independent reviewer grills every step to an explicit APPROVED. Role casting across models, spec-grilled-before-code, compressed anchor document (a `rjv-work-plan` plan), crash/compaction durability, model economy. Distilled from a live financial-systems build. |
| [`rjv-code-review`](./skills/rjv-code-review/SKILL.md) | Review a diff and its follow-up fixes against the domain's existing decisions, every owner of changed data, and reachable preservation states. Makes a code-only verdict explicit when runtime proof is unavailable. Also runs the round-numbered review loop for code and design reviews: Claude writes a brief file, the reviewer (Codex, opencode, Neon or a Claude session) writes a result file, both travelling over a `rjv-session-link` thread or by hand, all under `~/.reviews/` outside the repo, every path printed absolute, and each review's files deleted once it is done. |
| [`rjv-session-link`](./skills/rjv-session-link/SKILL.md) | The link between two agent sessions: one append-only thread file per topic that both sides watch every 20 seconds with a watcher script, and how the other session starts — foreground (the user opens it, the default) or background (Claude starts it, only when asked; `dispatch.sh` for Claude workers on another account, `agy -p` for Neon). Worker list, entry rules, rotation past 30 KB, and why a relayed approval is not the user's yes. Used by `rjv-agent-relay` and `rjv-code-review`. |
| [`rjv-agent-relay`](./skills/rjv-agent-relay/SKILL.md) | Lead a long job across agent sessions on other accounts and tools: split it into parts, track them in `PLAN.md`, write each part's seven-line brief (one worktree and branch per worker), check every result yourself, and merge from the lead. Runs over `rjv-session-link`. |
| [`rjv-codex-ollama-subagents`](./skills/rjv-codex-ollama-subagents/SKILL.md) | Run local Ollama models two ways. (a) With repo tools, as separate Codex or opencode processes: `gemma-explorer` for read-only recon, `gemma-worker` for scoped edits. (b) As a one-shot text function with no tools, via the bundled `ollama-chat.sh`: draft-from-spec, tests, classify, summarize. Covers install, Ollama serve tuning, runner time-budget flags, prompt rules, a verify mandate, and spike evidence. |
| [`rjv-pr-descriptions`](./skills/rjv-pr-descriptions/SKILL.md) | Write/update GitHub PR and GitLab MR descriptions for the tester. Every body has two sections, always present: what can be tested in the UI alone (journeys, each with a screenshot opened in Preview for the user) and what needs code or environment setup (checks, each with today, after, setup, and the command output that proves it). Hard caps, every step traced to a diff hunk, ticks only for steps actually run; preserves checked checkboxes and author content on update. A Claude Code hook reminds agents to load it whenever a PR or MR is created or edited. |
| [`rjv-github-image-upload`](./skills/rjv-github-image-upload/SKILL.md) | Upload local images to GitHub and embed in PRs/issues/comments — canonical `user-attachments` URLs (private repos stay private), via the `gh-image` CLI extension. Reminds agents a screenshot only reaches the user once uploaded; SSO and cookie fixes for failed uploads. |
| [`rjv-replica-screenshot`](./skills/rjv-replica-screenshot/SKILL.md) | The one PR screenshot for a journey when the real screen won't render locally (broken dev build, feature flag, unstageable state, backend-only change). Rebuild the actual component in HTML using the **real dumped server payload** strings, screenshot the after state, label it as payload-rendered. An honesty contract (real data only, faithful markup, explicit label) keeps it evidence, not a fabricated mockup. Pairs with `rjv-github-image-upload` + `rjv-pr-descriptions`. |
| [`rjv-hidpi-fullpage`](./skills/rjv-hidpi-fullpage/SKILL.md) | Full-page, full-width, real 2x screenshots with `agent-browser`, including apps whose body scrolls inside a fixed panel. The bundled `capture.sh` sets density by viewport emulation, loads lazy content, unclips inner panels, and fails if the image is not full width or is cut off. Also a read-only crawl procedure for cataloguing every page of an app. |
| [`rjv-viewport-targets`](./skills/rjv-viewport-targets/SKILL.md) | The screen sizes a web UI must work on, short laptop windows included (1366 × 768 leaves a 1351 × 625 page), and how to adapt to height without changing tall screens: a target matrix, which regions must fit, two opt-in height variants named for their purpose, `fit-screen` (800 tall or less) and `fit-screen-tight` (600 or less), combined with width breakpoints (Tailwind v4 and plain CSS), type that never shrinks, an `svh` height budget, and a fully-visible check per row. Measured on real Windows 11 in a client app. |
| [`rjv-agent-browser-notes`](./skills/rjv-agent-browser-notes/SKILL.md) | Field notes layered on the vendor `agent-browser` skill — the failures it doesn't name, each one paid for in a real debugging session. A liveness probe for the dead session that returns `✓ Done` while no input reaches the page (`doctor` passes anyway), the pointer sequence for Radix/shadcn triggers that ignore `.click()`, the native-setter dance for react-hook-form inputs, and the read-state mistakes that produce false bug reports. Load it alongside `agent-browser`. |
| [`rjv-jev-decisions`](./skills/rjv-jev-decisions/SKILL.md) | Hand closed-set decisions in a Claude Code or Codex session to Jev, TypeSafe's System One model, for about a second and a fraction of a cent each. Main use: pick the model tier for a delegated task (haiku/sonnet/opus, gpt-5.6-luna/terra or gpt-6-astra with effort, or local Ollama), with confidence and stakes gates applied in code. PreToolUse hooks for Claude Code and Codex fill in the model when a subagent is spawned without one, and every pick is logged for tuning. Also a keep-or-escalate check on a cheap worker's report, and a Build mode second opinion for `rjv-work-plan`. curl + jq scripts, exit 3 means fall back, never block. |
| [`rjv-subagents-claude`](./skills/rjv-subagents-claude/SKILL.md) | Claude Code only. How to delegate so Opus or Fable is spent only on judgment. It does mundane work itself only when that takes 1–2 minutes. The launcher splits the work so each piece fits, picks the cheapest capable worker (Haiku, Sonnet, Opus, or opencode for text-only work), writes the brief, and picks a time-budget box per task: 5 / 10 / 15 min for subagents, 2 / 5 for opencode. The box sizes the task; a worker is stopped only when clearly stuck. Then the launcher checks what comes back itself. |
| [`rjv-subagents-codex`](./skills/rjv-subagents-codex/SKILL.md) | The same delegation rules for Codex, where Astra or Sol is the big model. Adds the Codex sub-agent rungs (Luna, Terra, Astra) and local Ollama runners, with their own time boxes: 5–30 min for local models. |
| [`rjv-advisor-fable`](./skills/rjv-advisor-fable/SKILL.md) | Claude Code only. Use a Fable advisor for chosen sessions without changing global settings: launch with `claude --advisor fable`, keep Opus or Sonnet as main. Consults Fable at four checkpoints (plan lock, repeat error, before done, user asks), skips small tasks, and keeps legwork subagents from spending Fable tokens, since they inherit the advisor. |
| [`rjv-writing-skills`](./skills/rjv-writing-skills/SKILL.md) | Write, review and prune the instructions agents read: skills, `AGENTS.md`, `CLAUDE.md`. Decide who invokes a skill, separate steps from reference and move branch-only reference into sibling files, steer with leading words and checkable completion criteria, then delete what changes nothing. `REVIEW.md` audits an existing set of skills, in this repo or another project. `TESTING.md` proves a skill works by running it on a throwaway repo. Draws on Matt Pocock's `writing-for-agents` (MIT) and Emil Kowalski's writing notes, plus this repo's house prose. |
| [`rjv-opencode-agents`](./skills/rjv-opencode-agents/SKILL.md) | Launch delegated work on opencode (DeepSeek Flash, one retry on DeepSeek) under a liveness watcher, so a slow or dead run is caught while the launcher keeps working. `opencode-watch.sh` prints one event per line (START, ALIVE, STALL, KILL, EXIT, DONE) for Claude Code's Monitor or a Codex background command; it counts log, result, database and CPU changes as signs of life, kills after 4 silent checks or a hard cap, retries once on the second model, and fingerprints the git tree in repo mode. Text work runs in an empty directory, because opencode reads files and runs shell commands even without `--auto`. |
| [`rjv-ts-code-style`](./skills/rjv-ts-code-style/SKILL.md) | How TypeScript and TSX are written and wired in a pnpm monorepo. Imports by where the target lives: `./` in the same folder, the package name across packages, `@/` in bundled code, `#src/` (package.json `imports`) in Node-run code, never `../`. Kebab-case files, `exports` instead of barrels, Node built-ins only under `src/node/`, a shared tsconfig package, and strict TypeScript that Node's type stripping can run (no `enum`, no `any`). |
| [`rjv-monochart`](./skills/rjv-monochart/SKILL.md) | Draw a system as a terminal-native text diagram — box-drawing rails + `▼` arrows + 🟩🟦 state markers — for READMEs, comments, and chat. Topology or flow. Forces a PLAN→DRAW→VERIFY habit (no zero-shot misaligned drafts) and a house style so every diagram reads as one hand. Cheap, diffable, renders anywhere monospace does. |

## Philosophy

Skills here are evidence-backed: each one records what was actually
verified (and what failed) rather than aspirational instructions.

## Notes

- [Cost discipline for Claude Code](./docs/cost-discipline.md) — where the
  money actually goes on long sessions, and the global config setup to keep
  it down (re-applyable on a fresh machine).

## Local Ollama quick start

If this machine has Codex and Ollama, set up the local Codex home once:

```sh
skills/rjv-codex-ollama-subagents/scripts/install-codex-ollama-profile.sh
```

Run Ollama in a controlled terminal session when you want local agents:

```sh
OLLAMA_NUM_PARALLEL=2 OLLAMA_MAX_QUEUE=8 OLLAMA_CONTEXT_LENGTH=32768 OLLAMA_KEEP_ALIVE=30m ollama serve
```

Then run a local explorer or worker from the target repository, with a time
budget of 10, 20 or 30 minutes:

```sh
LOCAL_AGENT_MINUTES=10 skills/rjv-codex-ollama-subagents/scripts/local-codex-agent.sh \
  gemma-explorer "Read package.json and report its name."
```

## License

MIT
