# The review loop: round files

The loop branch of [`rjv-code-review`](SKILL.md). Read it when you write
a round brief, read a round result, or clean up after a review.

Claude writes a brief file, the reviewer (Codex, opencode or Neon, the
Antigravity CLI `agy`) writes a result file. Every reviewer carries the
same weight. Pick how the files travel:

| The reviewer session... | Mode |
|---|---|
| can run a shell watcher (Claude, Codex, opencode, Neon) | **thread**: the default |
| cannot, or the user asks to paste paths | **by hand**: the user pastes each brief path in and each result path back |

Then pick who starts the reviewer:

| Start | When | How |
|---|---|---|
| **foreground**: the default | always, unless the user asks for background | the user opens the reviewer session and hands it the thread path once |
| **background** | only when the user asks for it in this session | Claude reviewer: `rjv-agent-dispatch`. Neon: `agy -p "<read the brief, follow it, post in the thread>"` as a background command. Codex or opencode: their own skills (`codex:rescue`, `rjv-opencode-agents`) |

**Never start the reviewer session yourself unless the user asks for a
background start in this session.** Both starts post to the same thread.

```
~/.reviews/<project>/<topic>/round-1-brief.md    Claude writes
~/.reviews/<project>/<topic>/round-1-result.md   the reviewer writes
~/.reviews/<project>/<topic>/round-2-brief.md    Claude writes after fixing
...
```

Review files live outside the repo, so they never show up in git status
or a commit. `<project>` is the repo folder's name.

- `<topic>` is short and stable for the whole loop: `pr-4335`,
  `checkout-mandate-design`. Every round of one review shares it.
- Rounds count 1, 2, 3, ... Each round is its own pair of files. Write
  every round to new files and leave earlier rounds unchanged.
- **Every path you print is absolute**, from `/`. Expand `~` to the home
  directory, so no printed path is relative or starts with `~`.
  The user copies it straight into the other tool.
- In Claude Code, gather the facts (diff, SHAs, prior art, callers) with
  cheap subagents per `rjv-subagents-claude`. The big model writes the
  brief.
- End the reply with the brief's absolute path on its own line.

The review is **done** when a round comes back `CLEAN` or the user ends
the loop.

## Thread mode

One thread per review, in the topic folder, using the thread rules of
`rjv-agent-relay` (append-only heredoc entries, `## <n> · <lead|reviewer> · <time>`
headers, entries under 10 lines, its `scripts/watch-thread.sh`).

1. Write `~/.reviews/<project>/<topic>/THREAD.md`: a rules section (the
   lines above, plus "the reviewer posts `round N: <verdict>` and the
   result path; it never edits the repo"), then entry 1 linking the
   round-1 brief.
2. Foreground: give the user one line, once: `For the reviewer session: <absolute THREAD.md path>`.
   Background: start the reviewer as the table says, with the thread path in its prompt.
3. Start your watcher (`watch-thread.sh <THREAD.md> lead`) under Monitor
   with a 30-minute timeout; re-arm it on expiry. Then keep working on
   anything else; never sit in a wait.
4. When the reviewer's entry arrives, read its result file, fix, and
   post the next round's brief as a new entry. The user relays nothing.
5. The reviewer's watcher (`watch-thread.sh <THREAD.md> reviewer`)
   picks up each new round. If it has stopped, the user tells that
   session "next round".

Done when the round-1 entry is posted and your watcher is running.

## Brief file

Fill it by the rules in "Writing a brief for another reviewer" in
`SKILL.md`.

```markdown
# <Code | Design> review: <topic>, round <N>

Repo: <absolute repo path>
Branch / PR: <branch>, PR <number or none>
Range: <base SHA>..<head SHA>          (code review)
Design doc: <absolute path>            (design review)
Previous result: <absolute path of round N-1 result, or none>

## What changed and what must still work
<the promised behavior; the old behavior it must preserve>

## Claim to disprove
<the claim the change makes; leave your own conclusion out>

## Prior art
<existing features, predicates, producers and modes in the area, with
file paths; each fact marked "checked in code" or "not checked">

## Old findings (round 2 onward)
<each round N-1 finding, its status, and the commit that claims to fix it>

## Scope
<what to report on. Only code the change cannot reach is out of scope.>

## How to reply
1. Read <absolute path of the installed rjv-code-review SKILL.md, e.g.
   /Users/<you>/.agents/skills/rjv-code-review/SKILL.md> and follow it.
   This is a read-only review: edit, stage or commit nothing in the
   repo. The only file you write is the result file below.
2. Write your result to <absolute path of round-N-result.md>.
3. First line: `Round <N>: CLEAN | FINDINGS | INCONCLUSIVE`.
4. Round 2 onward: list each old finding as FIXED, OPEN or WITHDRAWN,
   with the code evidence.
5. Each new finding as its own block: WHAT, WHERE (file:line), SEVERITY
   (LOW | MEDIUM | HIGH), STATE (the reachable state that breaks), FIX.
6. Say what you inspected and what you did not run.
7. End your reply with the result file's absolute path on its own line.
8. Thread mode: append an entry to <absolute THREAD.md path> with the
   verdict line and the result path, then keep your watcher running.
```

## Reading a result

Read the round N result. Fix or dispute each finding, then write the
round N+1 brief that lists every old finding with its fixing commit.
Repeat until the review is done.

## Results stay in files until the review is done

A loop can run 10 to 20 rounds. Keep every round in the brief and
result files only. Posting each round to the PR or the issue buries the
thread and slows the loop.

When the review is done, write one summary in the place the project
records reviews (for example one PR comment with the head SHA, the
reviewers, the round count, what ran and any accepted risk). If the
project asks for none, write none.

## Cleaning up

- As soon as the review is done and its summary is written, delete
  `~/.reviews/<project>/<topic>/` and say so in one line. The summary is
  the record; the round files are not kept.
- Also delete the folder when the PR merges or closes.
- When you start a new loop, delete every topic folder under
  `~/.reviews/` whose PR has merged or closed. A folder for a still-open
  PR that sat 14 days is a stalled review: keep it and say so.
- Never delete a folder that holds `PLAN.md`, `to-lead/` or `to-<name>/`.
  It is a multi-session initiative, not a review. A review's own
  `THREAD.md` goes with its folder; stop your watcher first.

Done when: the summary is written (or the project asks for none) and
the topic folder is gone.
