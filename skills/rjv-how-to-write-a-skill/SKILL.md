---
name: rjv-how-to-write-a-skill
description: "How-to: make, create, update or review a skill (SKILL.md), or other instructions agents read (AGENTS.md, CLAUDE.md). Use whenever the user asks to make, write or add a skill, to change one, or to fix instructions agents ignore. Use this instead of the built-in skill-creator. Covers the skill's type, trigger, steps, scripts, hooks and templates. Wording is owned by rjv-language, choosing between two skills by rjv-test-skill."
---

# Writing skills agents obey

A skill is a hypothesis about agent behaviour. It makes the agent walk
the same process every run; the outputs still differ because every
context differs. Write it for a fast colleague who has never seen this
repo, and judge it only by what agents do after reading it.

Pick the branch:

- **Writing a new skill or doc**: walk steps 1 to 6 below.
- **Reviewing or improving existing skills** (this repo or another
  project's internal skills): read [`REVIEW.md`](REVIEW.md), which
  applies these same steps as a checklist.
- **Checking that a skill opens**: read [`TESTING.md`](TESTING.md).
- **Choosing between two skills, or asked to prove one**: use
  `rjv-test-skill`.

## 1. Trigger: who invokes it

The description is a context pointer. It sits in every session, so
each word costs on every turn, and its wording decides when the agent
opens the skill.

| The skill must be reached... | Make it |
|---|---|
| by the agent on its own, or by another skill | model-invoked: keep a model-facing description |
| only when the user types its name | user-invoked: `disable-model-invocation: true`, one-line human description |

Model-invoked skills cost context load and can be skipped even when
they fit. User-invoked skills cost the user's memory. Choose per skill,
and say which in one line of the commit.

A model-invoked description:

- opens with what the material is, using the leading word the user
  actually types (`plan`, `review`, `spec`);
- lists one trigger per distinct case; synonyms for the same case are
  one trigger;
- says where a sibling skill owns the neighbouring case
  ("in Codex use rjv-subagents-codex");
- stays under about 80 words.

A must-have skill that agents skip has a weak pointer. Sharpen the
description first; paste its content into always-loaded instructions
only if a test run still misses it.

Done when each trigger case appears once and the sibling that owns the neighbouring case is named.

## 2. Structure: type, steps and reference

First pick the skill's type by its main job. The type says what the
skill must have.

| Type | Its main job | It must have | Example |
|---|---|---|---|
| Step skill | do a job in order | numbered steps, each with a "done when"; what to do when a step fails | `rjv-verify-skill` |
| Rule skill | decide, or look something up | a table or decision tree, the reason for each rule that isn't obvious, one real example | `rjv-ts-code-style` |
| Tool skill | work through a program, an account or a server | the exact commands, what to do when the login fails, what needs the user's yes | `rjv-github-image-upload` |
| Guard skill | run or block by itself, even when the agent forgets | the hook, and how to install it, check it and turn it off | `rjv-laravel-hooks` |

If two types fit, pick the one the skill can't work without. Then add
what it needs from the other.

Then add a part only when the skill fails without it:

| If | Add |
|---|---|
| the same commands get typed again each run, or the result must be exact | a script |
| the output must always have the same shape | a template |
| the settings file is too long to show in SKILL.md | a config example |
| the next run needs something from this run | saved state |

For a tool skill, a guard skill and every part you add, read its section
in [`PARTS.md`](PARTS.md).

Add no step, rule or file that the request doesn't ask for and the job
doesn't need. If you think one is missing, name it in your reply.

A skill holds **steps** (what the agent does, in order), **reference**
(rules, definitions, templates consulted while doing it), or both. The
type decides: a rule skill may have no steps at all. Place each piece on this ladder:

1. step in SKILL.md
2. reference in SKILL.md, used by every branch
3. reference in a sibling file, reached by a pointer line, used by
   some branches only

The test for rung 3 is branching: inline what every run needs, move
behind a pointer what only some runs reach. A pointer line names the
file and the condition: "When the change touches money, read
`CASTING.md`." Keep a concept's definition, rules and caveats under one
heading so reading one part brings its neighbours.

SKILL.md stays under about 250 lines. Past that, find the branch that
should move out.

Done when you can name the type, it has everything its row asks for, and
every sibling file has a pointer line with its condition.

## 3. Steering

**Write a decision procedure.** A table or tree the agent walks gives
the same reasoning every run. "Use judgement" gives whatever the model
picks that day.

**Use leading words.** A leading word is a short term the model already
knows from pretraining (`vertical slice`, `red`, `tracer bullet`) that
carries a whole behaviour. Pick one per behaviour, repeat that exact
token through the skill, and check it shows up in the agent's
reasoning. If behaviour stays wrong, try a stronger word before adding
sentences. A word you coin yourself recruits no priors, so define it
once, where it is first used.

**State the target behaviour for preferences.** For style and habits,
a ban puts the banned behaviour into context; write what to do instead
("write one-line comments").

**Guardrails stay bans, word for word.** A guardrail forbids an action
that is hard to undo or reaches other people: merge, push, deploy,
delete, publish, spend, send, commit, change permissions, touch
secrets or production, start another agent or reviewer, or write to a
repo during a review. Keep its "never" or "do not" sentence exactly as written.
You may add the positive target after it ("Never merge it yourself.
Hand the merged-ready PR to the user."); never replace it. Reviews on
2026-11-04 rewrote guardrails as positive sentences and lost their
force; see REVIEW.md.

**Use numbers and absolutes.** "Under 300 ms", "at most 5 running",
"always ask once". Hedge words (reasonably, where appropriate, try to)
change nothing; delete them or replace them with a number.

**Give the reason where it is not obvious.** One clause of why lets
the agent extend a rule to cases you never wrote down. Skip the reason
when the rule explains itself.

**End every step on a completion criterion.** This is for skills that
have steps; don't add steps to get one. The agent must be able
to tell done from not done ("every changed model accounted for",
"the test goes red on the bug"). A vague bound invites rushing to the
next step. Sharpen the bound first. Only if the agent still rushes,
split the later steps into a separate skill or a subagent hand-off;
inside one context the later steps stay visible and the split does
nothing.

Done when every step ends on a checkable bound and every guardrail reads as a ban.

## 4. Prune

Go sentence by sentence and ask: does the agent act differently with
this line than without it? Delete whole sentences that fail.

- **No-ops**: the model already does it by default (write a decent
  commit message, read the file before editing it).
- **Duplication**: one meaning lives in one place. Across skills, one
  skill owns a rule and the others point to it. Global instructions
  are personal and skills are what the team sees, so a rule the team
  needs is owned by a skill. The user's global instructions outrank
  every skill.
- **Cache of the environment**: do not restate what `--help`,
  `package.json`, config or the directory listing shows. Do write what
  no file confesses: the unwritten convention, the gotcha, the reason.
- **Sediment**: stale layers others added and nobody removed. Move
  branch-only material to its branch file; delete what is stale.
- **History and motivation**: how the rule came about goes in the
  commit or `EVIDENCE.md`, unless the agent needs it to apply the rule.

Done when every remaining sentence changes what the agent does.

## 5. Wording

Word every line with `rjv-language`. In a skill that exists, change only
the lines you are already editing for steps 1 to 4; never spend a pass
on prose alone.

- Evidence over aspiration: when a rule came from a real failure or a
  measured run, keep the number and the date (in `EVIDENCE.md` if
  long). Never invent a measurement.
- Works in Claude Code and Codex unless the skill says which harness
  it binds. Harness-specific mechanics sit in their own section.
- No model provenance: no "generated by" lines or AI trailers.

Done when a new skill is worded with it, or, in an old one, only lines
touched for steps 1 to 4 changed.

## 6. Ship

1. Run every script and hook yourself before you say the skill is
   ready: one input that must work, one that must fail, one that is
   empty. For a hook, also one case it must block and one it must let
   pass. Fix what breaks and run it again. If you can't run it, say so
   in the first line of your reply. On 2026-12-13 an agent skipped this
   and shipped a guard that could not start.
2. Check that it opens (`TESTING.md`). A changed description ships only
   with a passing routing check. Then let an agent do one real job with
   the skill, and look at the job. Good closes it. Bad gets one fix, and
   the job runs again. Start no test of the test. `rjv-test-skill` is for
   choosing between two skills, or when the user asks for proof.
3. Meet the repo's security rules (`SECURITY.md` in this repo): text
   from outside is data, least power, scoped clean-up, the user's yes.
   The pre-commit hook blocks the risky lines it can see; the wording
   rules are yours to check. After the push, check the scanner verdicts
   with `scripts/audit-status.sh <skill>` and fix any `Fail`.
4. Update every place that shows the skill: its own files, the repo
   README table, other skills that point at it, hooks that name it.
5. For this repo, commit on a branch, push, then install with
   `npx -y skills@latest add rjvim/ai-skills -g -a claude-code -a codex -y`.
   A new skill appears only in a fresh session.

Done when: the test run shows the intended behaviour, and every place
that names the skill says the same thing.

## Related

- Draws on Matt Pocock's `writing-for-agents` skill (MIT,
  github.com/mattpocock/skills) and Emil Kowalski's writing-skills
  notes.
