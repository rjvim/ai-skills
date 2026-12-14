# Runtime: surviving drops

Read this when starting a long or overnight run, or after a compaction,
drop, or wake. `SKILL.md` §6 has the summary; this is the full drill.
Driving an OpenAI Codex CLI reviewer (15-minute cap, cancel-first,
orphan cleanup, sandbox limits) lives in `rjv-session-link`.

## Staying alive: the run must survive drops

Two failure modes WILL hit a long run: the reviewer hangs, and your own
connection drops mid-response. Same defense: **keep all state on disk.**

- **Resume pointer + reconcile-on-open.** Rewrite the anchor doc's
  `>>> RESUME HERE <<<` block (format in `rjv-work-plan`) at the END of
  every step, adding the hard rules for the step. Every resume
  (post-compaction, drop or wake) FIRST runs `rjv-work-plan`'s
  reconcile-on-open: **VERIFY each "done" against real code/db**, and
  compress if over the ceiling, before acting. Never trust a stale
  checkbox; a drop may have lost the edit it claims.
- **Commit each approved step immediately.** A drop then loses at most
  the in-flight edit.
- **Hand the grill off.** Hand the grill to a background command or a
  watcher subagent (`rjv-subagents-claude` or `rjv-subagents-codex`, "Run and watch"); the host wakes you when it exits.
  Never sleep or poll for it.
- **Idempotent steps.** You may re-enter mid-step after a drop, so make
  side effects replay-safe (dedup keys, upserts, already-done checks).
