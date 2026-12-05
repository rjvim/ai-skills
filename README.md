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

Each skill is either a **Mechanism** (how a tool, runner, hook or
transport operates) or a **How-to** (how to do one kind of work,
pointing to mechanism skills in one line each).

Install one skill on its own with `--skill <name>`:

```sh
npx skills@latest add rjvim/ai-skills --skill rjv-writing-skills
```

### How to write skills

Write the instructions agents read, then prove they work.

| Skill | Kind | What it does |
|---|---|---|
| [`rjv-writing-skills`](./skills/rjv-writing-skills/SKILL.md) | How-to | Write, review (`REVIEW.md`) and prune instructions agents read (`SKILL.md`, `AGENTS.md`, `CLAUDE.md`) and prove them by running (`TESTING.md`). |
| [`rjv-verify-skill`](./skills/rjv-verify-skill/SKILL.md) | How-to | Write or harden a repo's own `verify` skill: boot, drive, feature map, inspect, teardown. Done when a fresh session runs it cold three times in a row under five minutes each. |

### Plan and build

Keep a branch's plan, specs and progress, and run high-stakes builds.

| Skill | Kind | What it does |
|---|---|---|
| [`rjv-work-plan`](./skills/rjv-work-plan/SKILL.md) | How-to | Branch-scoped working memory: one committed `.plans/<branch>.md` per non-trivial branch (a `simple` branch gets none and follows `SIMPLE-LANE.md`), reconcile-on-open, ~400-line ceiling, real-time promotion to `_docs/`, `Build mode` classification (`simple` / `spec-driven` / `gated + spec-driven`), and post-merge archiving to `.plans/shipped/`. |
| [`rjv-fast-code`](./skills/rjv-fast-code/SKILL.md) | How-to | User-invoked (`/rjv-fast-code`) shortcut for `rjv-work-plan`'s `simple` lane (`SIMPLE-LANE.md`): one scoped change, smoke checks only, shipped and seen live. |
| [`rjv-spec-driven`](./skills/rjv-spec-driven/SKILL.md) | How-to | The durable-truth layer on top of `rjv-work-plan`: acceptance-criteria specs (`_docs/features/<area>/spec.md`) with test-backed status, glossaries (`CONTEXT.md`), immutable ADRs, two-axis (Spec + Standards) diff review, and `check_spec_coverage.py`. |
| [`rjv-gated-build`](./skills/rjv-gated-build/SKILL.md) | How-to | Adversarial multi-agent construction for high-stakes builds: independent reviewer grilling every slice to an explicit `APPROVED`, role casting (`CASTING.md`), spec-grilled-before-code, anchor doc (`ANCHOR-DOC.md`), and drop-safe runtime (`RUNTIME.md`). |
| [`rjv-progress-ticks`](./skills/rjv-progress-ticks/SKILL.md) | How-to | Progress bars drawn from a job's markdown task table (stage read from each row's State words), shown on a schedule, every 10 minutes by default; the table is updated from each report before the bars are drawn. |

### Test and review

Prove a change works and catch regressions before it merges.

| Skill | Kind | What it does |
|---|---|---|
| [`rjv-verify`](./skills/rjv-verify/SKILL.md) | How-to | How a change proves it works, phase by phase: pick the proof before code, run the change through the repo's verify skill, stop after three failed fix rounds, cheap checks before a commit with a plain "Verified by" sentence, one reviewer reading its rules from the base branch, and turning a missed bug into a rule. |
| [`rjv-test-types`](./skills/rjv-test-types/SKILL.md) | How-to | Which test proves a change: a decision tree between end-to-end flows, property tests (round trip, invariant, idempotency, equivalence) and differential tests against the old system, with how to keep each from being fooled. |
| [`rjv-code-review`](./skills/rjv-code-review/SKILL.md) | How-to | Review a diff, fix or design for behavioral regressions against existing predicates, producers and preservation states, and run the round-numbered review loop under `~/.reviews/` over `rjv-session-link`. |
| [`rjv-diff-checklist`](./skills/rjv-diff-checklist/SKILL.md) | How-to | A `REVIEW.md` checklist whose items fire on diff triggers (read from the base branch, findings tagged Important, Nit or Pre-existing), plus the stack-agnostic protected-files guard (`scripts/check-edits.sh`, `.protected-paths`, CI guard), pruning every three months, and reviewer recall evals. |
| [`rjv-laravel-hooks`](./skills/rjv-laravel-hooks/SKILL.md) | Mechanism | Install the Laravel pre-push hook (`scripts/pre-push`, macOS bash 3.2) under 60 seconds: database-reset guard, Pint, PHPStan, ratchets and touched Pest files (invoking `check-edits.sh` from `rjv-diff-checklist`). |

### Run other agents

Hand work to subagents, other sessions and local models.

| Skill | Kind | What it does |
|---|---|---|
| [`rjv-delegate`](./skills/rjv-delegate/SKILL.md) | How-to | Shared delegation policy so the big model is spent only on judgment: when to do it yourself, splitting, briefs, time boxes and the 2x hard limit, scripts over agents, machine hygiene, parallel limits, watching slow work off the main thread, unattended runs and checking results. |
| [`rjv-subagents-claude`](./skills/rjv-subagents-claude/SKILL.md) | Mechanism | Claude Code host mechanism: ladders, rung table (Haiku, Sonnet, Opus, plus opencode and local Ollama), time boxes and Claude-specific spawn rules. Loads `rjv-delegate` first. |
| [`rjv-subagents-codex`](./skills/rjv-subagents-codex/SKILL.md) | Mechanism | Codex host mechanism: ladders, rung table (Luna, Terra, Astra, opencode and local Ollama), time boxes and Codex-specific spawn rules (`fork_turns`). Loads `rjv-delegate` first. |
| [`rjv-opencode-agents`](./skills/rjv-opencode-agents/SKILL.md) | Mechanism | Launch and watch opencode runs (`scripts/opencode-watch.sh`, DeepSeek v4.1 Flash with one retry, liveness heartbeat, stall/cap kill, git-tree fingerprint, empty-dir text mode, optional local Ollama). |
| [`rjv-codex-ollama-subagents`](./skills/rjv-codex-ollama-subagents/SKILL.md) | Mechanism | Run local Ollama models as separate Codex or opencode processes with repo tools (`gemma-explorer`, `gemma-worker`, `local-codex-agent.sh`, `opencode-local.sh`) or as a one-shot text function (`ollama-chat.sh`), plus `SETUP.md`. |
| [`rjv-advisor-fable`](./skills/rjv-advisor-fable/SKILL.md) | Mechanism | Claude Code only: turn on and consult the Fable advisor server tool per session (`claude --advisor fable`) at four checkpoints, keeping legwork subagents from spending advisor tokens. |
| [`rjv-agent-relay`](./skills/rjv-agent-relay/SKILL.md) | How-to | Lead a long job across agent sessions: split into parts, track them in `PLAN.md`, write each part's seven-line brief (one worktree and branch per worker), check every result yourself, and merge from the lead over `rjv-session-link`. |
| [`rjv-session-link`](./skills/rjv-session-link/SKILL.md) | Mechanism | Shared append-only thread file (`watch-thread.sh` every 20 s) and session start rules: foreground by default, background only when asked (`dispatch.sh` for Claude workers, `agy -p` for Neon, and OpenAI Codex CLI runner rules with 15-minute cap, cancel-first and orphan cleanup). |

### Pull requests and screenshots

Describe a PR for its tester and show evidence from the browser.

| Skill | Kind | What it does |
|---|---|---|
| [`rjv-pr-descriptions`](./skills/rjv-pr-descriptions/SKILL.md) | How-to | Write or update GitHub PR and GitLab MR descriptions for the tester: two sections (`Test in the UI` and `Needs code or environment setup`), grounded steps, evidence, honest ticks, hard caps, preserving checked boxes and author content, plus `pr-body-hook.sh`. |
| [`rjv-github-image-upload`](./skills/rjv-github-image-upload/SKILL.md) | Mechanism | Upload local images to GitHub via the `gh-image` CLI and embed canonical `user-attachments` URLs (private repos stay private), with SSO and cookie troubleshooting. |
| [`rjv-replica-screenshot`](./skills/rjv-replica-screenshot/SKILL.md) | How-to | Produce a labeled HTML replica PR screenshot from real dumped server payload strings when the real screen will not render locally, under a strict honesty contract. |
| [`rjv-hidpi-fullpage`](./skills/rjv-hidpi-fullpage/SKILL.md) | Mechanism | Full-page, full-width, real 2x screenshots with `agent-browser` and `capture.sh`: viewport-emulation density, lazy-load scroll, unclipping fixed inner panels, and visual verification. |
| [`rjv-page-crawl`](./skills/rjv-page-crawl/SKILL.md) | How-to | Crawl a signed-in web app's read-only pages (reports, tables, detail pages, tabs) into a named high-DPI screenshot catalogue using `rjv-hidpi-fullpage`, under absolute read-only rules. |
| [`rjv-agent-browser-notes`](./skills/rjv-agent-browser-notes/SKILL.md) | Mechanism | Field notes layered on the vendor `agent-browser` skill: dead-session liveness probe, pointer sequence for Radix/shadcn triggers, native setter for react-hook-form, and read-state caveats. |

### UI and code style

Rules for screen sizes and TypeScript code.

| Skill | Kind | What it does |
|---|---|---|
| [`rjv-viewport-targets`](./skills/rjv-viewport-targets/SKILL.md) | How-to | Screen sizes a web UI must fit (including short laptop windows like 1351 × 625), two opt-in height variants (`fit-screen` and `fit-screen-tight`), non-shrinking reading type, `svh` height budget, and fully-visible checks. |
| [`rjv-ts-code-style`](./skills/rjv-ts-code-style/SKILL.md) | How-to | Strict TypeScript and TSX conventions in a pnpm monorepo: package-name / `./` / `@/` / `#src/` imports (never `../`), kebab-case files, `exports`, shared tsconfig package, no `enum` or `any`. |

### Diagrams

Draw flows, systems and wireframes.

| Skill | Kind | What it does |
|---|---|---|
| [`rjv-monochart`](./skills/rjv-monochart/SKILL.md) | How-to | Draw a system as a terminal-native text diagram (topology or flow) using box-drawing rails, `▼` arrows and leaf state markers via `PLAN -> DRAW -> VERIFY`. |
| [`rjv-decision-flowchart`](./skills/rjv-decision-flowchart/SKILL.md) | How-to | Draw a one-page PDF decision flowchart: a field's values, then a sub-field's values in labelled groups, each ending in one outcome; built from a JSON spec by `scripts/build.py`. |
| [`rjv-excalidash-drawing`](./skills/rjv-excalidash-drawing/SKILL.md) | How-to | Draw free-form diagrams on the local ExcaliDash board through its MCP: grid plan, one zone per pass, sticky notes and callouts, geometry check; imports `.excalidraw` files. |
| [`rjv-excalidash-wireframes`](./skills/rjv-excalidash-wireframes/SKILL.md) | How-to | Hand-drawn UI wireframes and journey boards on ExcaliDash: kit, web and mobile shells, every step a screen, sections and rows, numbering, draw only from the user's notes. |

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
