---
name: rjv-progress-ticks
description: "How-to: progress bars for a multi-task job, drawn from its markdown task table and shown on a schedule (default every 10 minutes). Use when the user asks for a progress bar, progress updates every N minutes, a regular status tick, or diligent tracking of work another session or agent is doing. The tracking table rules belong to the repo's own project skill; relay threads to rjv-session-link."
---

# Progress ticks

A tick is a progress picture drawn from the task table, never from memory.
The table is the source of truth; the bars only read it. So the table is
updated first, and the bars follow.

## 1. Find the table

Pick the markdown table that tracks the job: a project page's Tasks
table, a plan's task list. It needs an id column first and a `State`
column. Done when you can name the file and an id regex that picks
exactly the job's rows (for example `VDS-8[a-j]|VDS-11`).

If the job has no table, make one first, one row per piece of work, in
the file the repo's project skill names.

## 2. Write states the script reads

The script scores each row from words in its State cell:

| State cell contains | Stage | Bar |
|---|---|---|
| `todo`, `blocked` | not started | 0% |
| `doing` (any other text) | doing | 30% |
| `partial` | partial | 45% |
| `coded` | coded | 60% |
| `tested` | tested | 80% |
| starts with `done` or `merged` | done | 100% |
| `dropped` | dropped | left out of the total |

Keep the branch head and what it waits on in the same cell, after the
word: `doing (coded on crm-g2 cef5ae7f; waits test phase)`. Done when
every row's cell starts with or contains one of these words.

## 3. Draw once

```sh
<this skill's dir>/scripts/progress.sh [--thread <THREAD.md>] \
  "<title>|<tasks.md>|<id-regex>|all" \
  "<title>|<tasks.md>|<id-regex>|active"
```

- `all`: a total bar and one bar per row.
- `active`: only rows in progress, by id and name; one line when none.
  Use it for a later stage that should show only once something starts.
- `--thread`: adds the last entry header of a relay thread.
- `--commits "<repo>|<ref-glob>|<minutes>"` (repeat it per repo): fetches the repo and lists
  commits on matching branches (for example `origin/crm-*`) in the last
  `<minutes>`, newest first. Use it on every tick of coding work, so
  movement between stages shows; set minutes to the tick interval.

Show the output in a code block. Done when the bars match the table.

## 4. Schedule the tick (Claude Code)

Create a recurring job with CronCreate, `*/10 * * * *` unless the user
names another interval. Its prompt:

```text
Progress tick. First, if a report arrived (relay thread, agent result)
that the task table does not yet show, update those rows and commit.
Then run: <the exact progress.sh command from step 3> and show its
output in a code block, with one bold line on top saying what changed
since the last tick (bars that moved, or the count of commits) (or "No change since the last update."), plus any
open N items waiting on the user. Nothing else.
```

Tell the user the first run time the tool returns, that ticks fire only
while the session is idle, and that the job ends with the session or
after 30 days. Codex has no scheduler: draw on request instead.

## 5. On every report, not only on ticks

When a worker reports, update its rows and commit in the same turn, so a
tick never shows stale state. When the job is done, delete the job with
CronDelete and say so.
