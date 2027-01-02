# ai-skills

> All the skills here are a side-effect of domain-expertise. AI doesn’t
> replace such expertise, it amplifies what you can get out of it and
> makes you way better relative to others.
>
> — Emil Kowalski, [Skills For Designers and Engineers](https://github.com/emilkowalski/skills)

An agent asked the same thing twice gives two different answers. A
skill makes it walk the same process every time, so the work comes out
the way you would have done it. Teaching an agent how you operate is
how you make AI predictable.

This repo is the way one engineer works, written down as skills you
can install and read. They follow the open
[Agent Skills](https://agentskills.io) standard (`SKILL.md`), so they
work in Claude Code, OpenAI Codex, Cursor and any agent that reads the
format. Everything here is MIT licensed: install it, copy it, change
it.

Read this page as a tutorial. Each step adds one set of skills, in the
order you would use them.

## Stages

Like [CNCF projects](https://www.cncf.io/project-metrics/), every skill
carries a stage, so you know how far to trust it.

| Stage | Means | Rule |
|---|---|---|
| Graduated | Proven in daily work. Install it and rely on it. | Loaded in 15 or more agent sessions, or read 150 or more times by Codex. |
| Incubating | In real use, still changing. | Loaded in 3 or more sessions, or read 20 or more times by Codex. |
| Sandbox | Written, barely run. Expect gaps. | Everything else. |

Stages come from counting how often agents actually loaded each skill
in past sessions. A skill moves up when its use does.

## Step 1. Install

With the [skills CLI](https://skills.sh), pick your agents:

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

To install one skill on its own, add `--skill <name>`:

```sh
npx skills@latest add rjvim/ai-skills --skill rjv-how-to-write-a-skill
```

## Step 2. Learn to write skills

The first step is a habit of mind: whenever you catch yourself telling
an agent the same thing twice, write it down as a skill.
`rjv-how-to-write-a-skill` is where to start. It shows how to write a skill
an agent actually follows. `rjv-language` words it, and `rjv-test-skill`
proves that it helps.

| Skill | Stage | What it does |
|---|---|---|
| [`rjv-how-to-write-a-skill`](./skills/rjv-how-to-write-a-skill/SKILL.md) | Graduated | Write, review (`REVIEW.md`) and prune instructions agents read (`SKILL.md`, `AGENTS.md`, `CLAUDE.md`), with the parts a skill may need (`PARTS.md`) and a check that it opens (`TESTING.md`). |
| [`rjv-language`](./skills/rjv-language/SKILL.md) | Sandbox | One plain language for replies, skills, briefs and docs: every fact kept, one name for one thing, short lines. |
| [`rjv-test-skill`](./skills/rjv-test-skill/SKILL.md) | Sandbox | Prove that a skill makes the work better: no skill, this skill and a rival on the same inputs, judged blind by two models. |
| [`rjv-verify-skill`](./skills/rjv-verify-skill/SKILL.md) | Sandbox | Write or harden a repo's own `verify` skill: boot, drive, feature map, inspect, teardown. Done when a fresh session runs it cold three times in a row under five minutes each. |

## Step 3. Plan and build

Give each branch a plan the agent keeps up to date, write specs before
code, and add an independent reviewer when the build is high stakes.

| Skill | Stage | What it does |
|---|---|---|
| [`rjv-work-plan`](./skills/rjv-work-plan/SKILL.md) | Graduated | Branch-scoped working memory: one committed `.plans/<branch>.md` per non-trivial branch (a `simple` branch gets none and follows `SIMPLE-LANE.md`), reconcile-on-open, ~400-line ceiling, real-time promotion to `_docs/`, `Build mode` classification (`simple` / `spec-driven` / `gated + spec-driven`), and post-merge archiving to `.plans/shipped/`. |
| [`rjv-fast-code`](./skills/rjv-fast-code/SKILL.md) | Incubating | User-invoked (`/rjv-fast-code`) shortcut for `rjv-work-plan`'s `simple` lane (`SIMPLE-LANE.md`): one scoped change, smoke checks only, shipped and seen live. |
| [`rjv-spec-driven`](./skills/rjv-spec-driven/SKILL.md) | Graduated | The durable-truth layer on top of `rjv-work-plan`: acceptance-criteria specs (`_docs/features/<area>/spec.md`) with test-backed status, glossaries (`CONTEXT.md`), immutable ADRs, two-axis (Spec + Standards) diff review, and `check_spec_coverage.py`. |
| [`rjv-gated-build`](./skills/rjv-gated-build/SKILL.md) | Graduated | Adversarial multi-agent construction for high-stakes builds: independent reviewer grilling every slice to an explicit `APPROVED`, role casting (`CASTING.md`), spec-grilled-before-code, anchor doc (`ANCHOR-DOC.md`), and drop-safe runtime (`RUNTIME.md`). |
| [`rjv-progress-ticks`](./skills/rjv-progress-ticks/SKILL.md) | Sandbox | Text bars from a job's markdown task table (stage read from each row's State words), with recent commits and the worker accounts' usage meters, shown when the user asks or a worker reports, on a schedule only when asked; a picture in T3 Code on request; the table is updated from each report. |

## Step 4. Test and review

Decide how a change proves it works before you write it, then catch
regressions before it merges.

| Skill | Stage | What it does |
|---|---|---|
| [`rjv-verify`](./skills/rjv-verify/SKILL.md) | Sandbox | How a change proves it works, phase by phase: pick the proof before code, run the change through the repo's verify skill, stop after three failed fix rounds, cheap checks before a commit with a plain "Verified by" sentence, one reviewer reading its rules from the base branch, and turning a missed bug into a rule. |
| [`rjv-coordinated-review`](./skills/rjv-coordinated-review/SKILL.md) | Sandbox | Review a teammate's PR and run the to-and-fro with its author on Slack: each round is one checklist comment on the PR, one thread per PR with a one-line link to that comment, feedback posted as soon as it is ready, every message mirrored in a Slack relay file (`~/Projects/agent-files/relay/slack/<repo>/pr-<n>.md`) and the threads re-read when asked, at most once an hour, new commits re-reviewed in the same thread until the PR merges or closes. |
| [`rjv-test-types`](./skills/rjv-test-types/SKILL.md) | Sandbox | Which test proves a change: a decision tree between end-to-end flows, property tests (round trip, invariant, idempotency, equivalence) and differential tests against the old system, with how to keep each from being fooled. |
| [`rjv-code-review`](./skills/rjv-code-review/SKILL.md) | Graduated | Review a diff, fix or design for behavioral regressions against existing predicates, producers and preservation states, and run the round-numbered review loop under `~/Projects/agent-files/reviews/` over `rjv-session-link`. |
| [`rjv-diff-checklist`](./skills/rjv-diff-checklist/SKILL.md) | Sandbox | A `REVIEW.md` checklist whose items fire on diff triggers (read from the base branch, findings tagged Important, Nit or Pre-existing), plus the stack-agnostic protected-files guard (`scripts/check-edits.sh`, `.protected-paths`, CI guard), pruning every three months, and reviewer recall evals. |

## Step 5. Run other agents

Keep the expensive model for judgment. Hand searching, reading and
waiting to subagents and other sessions.

| Skill | Stage | What it does |
|---|---|---|
| [`rjv-task-list`](./skills/rjv-task-list/SKILL.md) | Sandbox | One durable task list per repo ([Beads](https://github.com/gastownhall/beads)) shared by the lead, its workers and later sessions in any agent: private setup, one named worker per task, claim, check, close, and a picture of the list in T3 Code (`scripts/picture.py`). |
| [`rjv-agent-relay`](./skills/rjv-agent-relay/SKILL.md) | Incubating | Lead a long job across agent sessions: split into parts, track them in `PLAN.md`, write each part's seven-line brief (one worktree and branch per worker), check every result yourself, and merge from the lead over `rjv-session-link`. |

## Step 6. Show the work

Write each PR for the person who tests it, with screenshots taken from
the real app.

| Skill | Stage | What it does |
|---|---|---|
| [`rjv-pr-descriptions`](./skills/rjv-pr-descriptions/SKILL.md) | Graduated | Write or update GitHub PR and GitLab MR descriptions for the tester: two sections (`Test in the UI` and `Needs code or environment setup`), grounded steps, evidence, honest ticks, hard caps, preserving checked boxes and author content, plus `pr-body-hook.sh`. |
| [`rjv-replica-screenshot`](./skills/rjv-replica-screenshot/SKILL.md) | Incubating | Produce a labeled HTML replica PR screenshot from real dumped server payload strings when the real screen will not render locally, under a strict honesty contract. |
| [`rjv-page-crawl`](./skills/rjv-page-crawl/SKILL.md) | Sandbox | Crawl a signed-in web app's read-only pages (reports, tables, detail pages, tabs) into a named high-DPI screenshot catalogue using `rjv-hidpi-fullpage`, under absolute read-only rules. |

## Step 7. Hold a style

Fix the screen sizes a UI must fit, review a screen against them, and set the shape TypeScript code takes.

| Skill | Stage | What it does |
|---|---|---|
| [`rjv-viewport-targets`](./skills/rjv-viewport-targets/SKILL.md) | Sandbox | Screen sizes a web UI must fit (including short laptop windows like 1351 × 625), two opt-in height variants (`fit-screen` and `fit-screen-tight`), non-shrinking reading type, `svh` height budget, and fully-visible checks. |
| [`rjv-screen-review`](./skills/rjv-screen-review/SKILL.md) | Sandbox | Review a web screen you did not build from the running app: every state at phone, short phone, short Windows laptop, standard and tall sizes, a measuring script (top of the page reachable, space under the last line, sides, cut-off text, sideways scroll, tap size, main button, shared edges, fonts and pictures loaded, where the content sits against today's page), a fixture check for the script, a fixed report, and which `emil-*` skill to open for each kind of fault. |
| [`rjv-ts-code-style`](./skills/rjv-ts-code-style/SKILL.md) | Sandbox | Strict TypeScript and TSX conventions in a pnpm monorepo: package-name / `./` / `@/` / `#src/` imports (never `../`), kebab-case files, `exports`, shared tsconfig package, no `enum` or `any`. |

## Step 8. Draw it

When a system, flow or screen is easier to see than to read, draw it.

| Skill | Stage | What it does |
|---|---|---|
| [`rjv-monochart`](./skills/rjv-monochart/SKILL.md) | Graduated | Draw a system as a terminal-native text diagram (topology or flow), or a user's happy paths as a pathchart, using box-drawing rails, `▼` arrows and leaf state markers via `PLAN -> DRAW -> VERIFY`. |
| [`rjv-decision-flowchart`](./skills/rjv-decision-flowchart/SKILL.md) | Sandbox | Draw a one-page PDF decision flowchart: a field's values, then a sub-field's values in labelled groups, each ending in one outcome; built from a JSON spec by `scripts/build.py`. |
| [`rjv-excalidash-drawing`](./skills/rjv-excalidash-drawing/SKILL.md) | Incubating | Draw free-form diagrams on Excalidraw Plus (local ExcaliDash is paused): grid plan, one zone per pass, sticky notes and callouts, geometry check; imports `.excalidraw` files. |
| [`rjv-excalidash-wireframes`](./skills/rjv-excalidash-wireframes/SKILL.md) | Sandbox | Hand-drawn UI wireframes and journey boards on Excalidraw Plus: kit, web and mobile shells, every step a screen, sections and rows, numbering, draw only from the user's notes. |

## Mechanisms

The steps above say what to do. Mechanism skills say how one tool,
runner, hook or connection works. You rarely load them yourself: a
step's skill names the mechanism it needs, and the agent loads it.

| Skill | Stage | What it does |
|---|---|---|
| [`rjv-session-link`](./skills/rjv-session-link/SKILL.md) | Incubating | Outside T3 Code only (there, use its `delegate_task`). Shared append-only thread file (`watch-thread.sh` every 20 s) and session start rules: foreground by default, background only when asked (`dispatch.sh` for Claude workers, `agy -p` for Neon, and OpenAI Codex CLI runner rules with 15-minute cap, cancel-first and orphan cleanup). |
| [`rjv-opencode-worker`](./skills/rjv-opencode-worker/SKILL.md) | Sandbox | Drive an opencode session as a worker: it does not wake on watcher output, so the lead posts every item with `relay-opencode.sh` (compacts the session, appends the entry, nudges through the opencode server API), plus `watch-context.sh` to flag oversized requests and the Ollama context-limit config. |
| [`rjv-subagents-claude`](./skills/rjv-subagents-claude/SKILL.md) | Graduated | Claude Code delegation: when to delegate, splitting, briefs, ladders, rung table (Haiku, Sonnet, Opus), time boxes and the 2x stop, watching slow work, parallel limits, checking results. |
| [`rjv-subagents-codex`](./skills/rjv-subagents-codex/SKILL.md) | Incubating | Codex delegation: when to delegate, splitting, briefs, ladders, rung table (Luna, Terra, Astra), time boxes and the 2x stop, watching slow work, parallel limits, checking results, spawn rules (`fork_turns`). |
| [`rjv-advisor-fable`](./skills/rjv-advisor-fable/SKILL.md) | Incubating | Claude Code only: turn on and consult the Fable advisor server tool per session (`claude --advisor fable`) at four checkpoints, keeping legwork subagents from spending advisor tokens. |
| [`rjv-agent-browser-notes`](./skills/rjv-agent-browser-notes/SKILL.md) | Graduated | Field notes layered on the vendor `agent-browser` skill: dead-session liveness probe, pointer sequence for Radix/shadcn triggers, native setter for react-hook-form, and read-state caveats. |
| [`rjv-hidpi-fullpage`](./skills/rjv-hidpi-fullpage/SKILL.md) | Incubating | Full-page, full-width, real 2x screenshots with `agent-browser` and `capture.sh`: viewport-emulation density, lazy-load scroll, unclipping fixed inner panels, and visual verification. |
| [`rjv-github-image-upload`](./skills/rjv-github-image-upload/SKILL.md) | Graduated | Upload local images to GitHub via the `gh-image` CLI and embed canonical `user-attachments` URLs (private repos stay private), with SSO and cookie troubleshooting. |
| [`rjv-laravel-hooks`](./skills/rjv-laravel-hooks/SKILL.md) | Sandbox | Install the Laravel pre-push hook (`scripts/pre-push`, macOS bash 3.2) under 60 seconds: database-reset guard, Pint, PHPStan, ratchets and touched Pest files (invoking `check-edits.sh` from `rjv-diff-checklist`). |

## How these skills are written

Each skill records what was actually run and what failed. A rule that
came from a real failure keeps its date and number. Nothing here is a
wish about how an agent should behave.

## Notes

- [Security rules](./SECURITY.md): what the pre-commit hook blocks, and
  how to check the scanner verdicts installers show. Turn the hook on
  once per clone with `git config core.hooksPath .githooks`.
- [Status line setup for AI CLIs](./statusline/README.md): the same
  status line in Claude Code, Codex, Antigravity and opencode, set up by pasting one prompt.
- Extra Claude Code profiles (`CLAUDE_CONFIG_DIR`):
  `scripts/claude-profile.sh <name>` gives `~/.claude-<name>` the same
  settings, hooks, status line, skills and plugins as `~/.claude`. The
  profile's own settings win, the old file is backed up, and
  `--dry-run` shows what it would change. Safe to run again.
- [Cost discipline for Claude Code](./docs/cost-discipline.md) — where the
  money actually goes on long sessions, and the global config setup to keep
  it down (re-applyable on a fresh machine).

## Retired

Skills we stopped using live in [`retired/`](./retired/). They no longer
install, and no other skill points to them.

- `rjv-opencode-agents`: watched opencode runs as a cheap delegation lane.
- `rjv-codex-ollama-subagents`: local Ollama models as Codex or opencode
  workers.
- `rjv-delegate`: delegation policy. Its rules now stand in
  `rjv-subagents-claude` and `rjv-subagents-codex`.

## License

MIT
