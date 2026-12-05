# Status line spec

Every CLI's status line must look and behave like this. The Claude Code
line is the reference: `claude-code/statusline.sh` draws it today.

```
RJVIM/ai-skills · main · clean                ctx ██░░░░░░░░ 18%  5h 12%  week 4%  Opus 5.5 (Thinking)
└──────────── left, flush left ─┘              └──────────────── right, flush right ───────────────┘
```

One row. Left part starts at column 1. Right part ends at the right
edge. Spaces fill the gap between them.

## Left part

Three segments, joined by ` · ` (space, middle dot U+00B7, space) drawn
dim.

| # | Segment | What it is | Example | Colour |
|---|---|---|---|---|
| L1 | Folder | The current folder and its parent folder, joined by `/`. Folder directly in home: `~/name`. Home itself: `~/`. Add `@<worktree>` when inside a git worktree. | `RJVIM/ai-skills` | cyan |
| L2 | Branch | Current git branch. Detached head: short commit hash. Not a git repo: leave L2 and L3 out. | `main` | cyan |
| L3 | State | `clean` if `git status --porcelain` prints nothing, else `dirty`. | `clean` | `clean` green, `dirty` yellow |

## Right part

Segments separated by two spaces. Labels are grey; values carry the
colour.

| # | Segment | What it is | Example | Colour |
|---|---|---|---|---|
| R1 | Context | Label `ctx`, a 10-cell bar, then the percent of the context window used, rounded. | `ctx ██░░░░░░░░ 18%` | label grey; bar and number by level |
| R2 | 5-hour limit | Label `5h`, then the percent of the 5-hour usage limit used. | `5h 12%` | label grey; number by level |
| R3 | Weekly limit | Label `week`, then the percent of the weekly usage limit used. | `week 4%` | label grey; number by level |
| R4 | Model | The model's display name. Add ` (Thinking)` when thinking or reasoning is on, ` (Fast)` for fast mode, ` (Thinking, Fast)` for both. | `Opus 5.5 (Thinking)` | magenta |

**Always show used, never left.** If the CLI gives "remaining", show
`100 - remaining`. A limit of 99% left is shown as `1%`.

**Other limit windows.** If the plan has a different window instead of
5 hours or a week (daily, monthly), show it in the same place with its
own short label: `day`, `month`. Same rules.

## The bar (R1)

- 10 cells. Filled cells = percent ÷ 10, rounded; any usage above 0%
  fills at least 1 cell.
- Filled cells: solid block in the level colour. Empty cells: dark grey
  track (256-colour 238).
- Draw cells as coloured spaces (background colour), not `▰` or `█`
  glyphs. Block glyphs are "ambiguous width": some CLIs count them as
  two columns and cut the end of the line off.
- No colour available: `#` for filled, `-` for empty.

## Level colours

Used for the bar and for the R1, R2 and R3 numbers.

| Used | Colour | ANSI |
|---|---|---|
| under 50% | green | `32`, background `42` |
| 50% to 64% | yellow | `33`, background `43` |
| 65% to 79% | orange | 256-colour `208` |
| 80% and above | red | `31`, background `41` |

Other colours: cyan `36`, magenta `35`, grey `90`, dim `2`.

## Missing data

- A number the CLI does not provide: leave that whole segment out,
  label included. Never show `0%`, `?` or `n/a` for a missing number.
- Never read login tokens or call a usage API to get a number the CLI
  does not hand you.
- Not in a git repo: left part is only L1.

## Width

- Measure width in characters, not bytes.
- Keep a right margin so the CLI does not cut the line. Claude Code
  needs 6 columns; find the right number for your CLI by checking that
  the last character of the model name shows.
- Too narrow for both parts: keep the right part whole and cut the
  start of L1, marking the cut with `…`.

## Cost

The line redraws often. One process for the session data, at most two
`git` calls per redraw. Nothing that waits on the network.

## When the CLI cannot do all of this

Build the closest thing the CLI allows, then list in that CLI's README
which rows of this spec it cannot meet and why (for example "no custom
command, built-in items only: no bar, no right alignment").
