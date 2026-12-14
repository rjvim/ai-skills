# Simple lane (fast code)

Read this when `rjv-work-plan` classifies a branch as `Build mode: simple`
(one component, bug, visual fix, config or doc whose complete intent fits
in one sentence) or when invoked via `/rjv-fast-code`. No plan file, no
spec; the commit message carries the intent.

If the request involves new architecture, public API, migration, money,
security, or "critical", leave this lane and let `rjv-work-plan` pick
`spec-driven` or `gated + spec-driven`.

## 1. Scope in one line

Write the scope as one sentence before touching code. Do only that.
**Never fold a second change into the same commit.** Anything else you
or a reviewer notice goes on a list for the user in the final report.

Done when the scope line is written and every edit serves it.

## 2. Start now, one worker

Do it yourself, or hand it to exactly one agent. Start immediately: a
simple-lane task is outside any agent cap and never waits behind a
long-running job. No orchestration, no fan-out, no plan file.

Done when work started within a minute of the request.

## 3. Fix at the source

If the defect comes from a shared library or design system that other
apps consume, fix it there, release it, and bump the app. Do not patch
around it in the app. The fix still covers only the one scoped thing.

Done when the fix sits in the package that owns the defect.

## 4. Smoke only

Run the type check and lint for the touched files, if that takes under a
minute. That is the whole test run. Do not run full unit suites, browser
suites, production builds, screenshot rounds or design reviews unless the
user asks (full unit suites run before a library release unless waived).
If a pre-push hook runs heavier suites, tell the user once and ask
whether to skip it for this push.

A check still failing after three fix attempts: stop and bring the user
the output (`rjv-verify` phase 3).

Done when smoke passed and nothing heavier ran unasked.

## 5. Ship

Ship directly only where the user has allowed it for this repo, in the
conversation or in the repo's own `AGENTS.md` or skill (for a
non-critical app, push to `main` and let the hosting build be the gate;
a library may release without suites if waived).

**Never force push. Never commit local links, `file:` overrides or
workarounds.** Without direct-ship permission, push a branch and ask
once.

At most one independent review, and only for a library release, scoped
to the change, with out-of-scope findings listed separately. A small app
fix gets no review.

Done when the change is pushed and the deploy has started.

## 6. See it live, once

Wait for the deploy in the background (`rjv-subagents-claude` or `rjv-subagents-codex`, "Run and watch"), then open the
live page and look at the one changed thing: one screenshot, one width.
Use the repo's `verify` skill when there is one.

**Never tell the user it is fixed before you have seen it fixed.**
Pushed is not live, and live is not verified.

Done when the screenshot shows the fix on the live URL.

## Report

One screen: what changed, where it is live, what you saw, and the list
of things noticed but not done. No process narration.
