---
name: rjv-monochart
description: "How-to: draw a system as a terminal-native text diagram (boxes, rails, arrows) for a README, code comment or chat. Covers topology (fan-out), flow (decisions, loops) the compact mini-monochart, and the pathchart (a user's happy paths with what can go wrong at each step), via PLAN-DRAW-VERIFY. Triggers: monochart, mini-monochart, pathchart, happy paths, user journey as text, draw a flowchart, flowchart this, diagram it, draw the flow, ascii diagram, terminal diagram, box diagram, sketch the architecture, show the topology."
---

# monochart: draw a system in text, in the terminal

WHAT: box + arrow picture. pure text. no render tool. goes in README, comment, chat.
WHY: cheap. read at glance. git-diffable. renders anywhere monospace runs.
TWO KINDS: **topology** (boxes fan out, who talks to who) · **flow** (decisions, loops, steps).
USER'S STEPS + what can go wrong at each: that is a **pathchart**. read `pathchart.md`, skip the rest of this file.

> **VOICE: read this first.** This file is written terse to stay small. The
> diagram you draw is written in plain words for a stranger: `return
> response`, not `RET`; `buy call option`, not `BUY CE`; `holds one
> position`, not `slot`. Spell out every abbreviation and every piece of
> internal jargon, so nothing needs a decoder. Terse file, readable diagram.

## always 3 steps: PLAN, DRAW, VERIFY

model draws ascii badly on first try: misaligns, wrong branches. so:

1. **PLAN**: pick kind. count boxes. pick ONE center column. list every branch + its label.
2. **DRAW**: one entry at top. flow top→down. hang children under parent. mirror branches.
3. **VERIFY**: run checklist below. fix. show user only the chart that passes every check.

## charset: house style

- rails: `│ ─ ┌ ┐ └ ┘ ┬ ┴ ├ ┤ ┼`
- arrows: `▼ ▲ ▶ ◀`
- box: `┌──┐` / `│..│` / `└──┘`
- state markers (leaves only): 🟩 good/return · 🟦 write/side-effect · 🟥 stop/fail · 🟨 wait

RULE: box-drawing = rails. emoji = END-STATE only, 1 per terminal leaf, add legend if >1 kind (a loop's last node before its return counts as a leaf).

## patterns (steal these)

fan-out (topology):
```
       FEED
         │
   ┌─────┴─────┐
   ▼           ▼
┌─────┐     ┌─────┐
│  A  │     │  B  │
└─────┘     └─────┘
```

decision: split, label both sides:
```
  signal?
  ┌──┴──┐
no│     │yes
  ▼     ▼
 wait  BUY 🟦
```

loop-back: close the cycle, draw the return:
```
 SELL 🟩
   │
   └──▶ back to top
```

## example 1: topology (two bots, one feed)
```
          📡 TICK FEED
                 │
        ┌────────┴────────┐
        ▼                 ▼
 ┌─────────────┐   ┌─────────────┐
 │    BOT 1    │   │    BOT 2    │
 │   model 1   │   │ models 1, 2 │
 └──────┬──────┘   └──────┬──────┘
        ▼                 ▼
    BUY/SELL          BUY/SELL
```

## example 2: flow (decision + marker + loop)
```
      🌐 REQUEST
          │
          ▼
   ┌─────────────┐
   │ API GATEWAY │
   └──────┬──────┘
       auth ok?
     ┌────┴────┐
  yes│         │no
     ▼         ▼
 ┌───────┐   reject
 │ CACHE │   401 🟥
 └───┬───┘
 cache hit?
  ┌──┴──────┐
no│         │yes
  ▼         ▼
fetch DB,  return
cache it🟦 cached🟩

🟩 return · 🟦 write · 🟥 stop
```

## mini-monochart: compact, no boxes

user's name for the small form. ask: "mini-monochart". use when asked for it, or for a branching flow that fits in 6 lines. chat replies otherwise follow the layout table in the global instructions ("How a diagram is laid out").
- no boxes. node = plain words. rails `─ ┬ ┴ ├ └ ┄` + arrows `─>` only. glyph and layout rules: style card below.
- one row per path. branches hang off a `┐ ┘ ├ └` join. dashed `┄┄` = loop back.
- label conditions on the rail: `yes ─>`, `no ─>`.
- at most 6 lines, at most 65 wide. bigger → full monochart.
```
5.7 Nominees ─┐
5.10 E-sign ──┴─> Create profile + MF account ─> Created?
                   yes ─> 5.11 Folio created ─> 7. Home
                   no  ─> 5.11 Creation failed ┄┄ try again ┄┄> create
```
two straight paths to compare: one row each, aligned.
```
compliant       … 5.6 Bank → 5.7 Nominees → done
not compliant   … 5.6 Bank → 5.7 Nominees → 5.8 Signature → …
```

## mini-monochart style card

This card governs the mini form only. Which layout a chat reply uses (boxes across, boxes down, tree, sections) is set by the global instructions, "How a diagram is laid out". Rajiv, 2026-12-12: one shape for every reply was unreadable.

- SET, nothing else: rails `─ │ ├ └ ┬ ┴ ┐ ┘` · arrow `─>` · loop `┄>` · marks 🟩 ok · 🟦 write · 🟥 fail · 🟨 wait
- BANNED in charts: `→ ▶ -> ──> ✓ ✗ ✅ ❌`. One arrow, one mark set. Mixed glyphs read as noise.
- MARKS: one per terminal leaf, at line END only. Emoji are 2 cells wide, so mid-line they push columns.
- LAYOUT, pick one:
  - tree: parent line, children `├─` and last `└─`, indent 2.
  - branches: question, children indent 2 under it, `yes ─>` / `no  ─>`.
  - ledger: `thing  state`, two columns, state last.
  - before/after: header row, one row per thing, columns aligned.
- ALIGN: pad labels with spaces so every `─>` shares one column. Spaces only, never tabs.
- LABEL: subject first, plain words, at most 6 words, no jargon, no prose. Longer? Put the detail under the chart.
- WIDTH: at most 65 columns, at most 6 lines (same as above). More? Chart the coarse shape, offer the zoom.
- A straight sequence with no branch is a line: `A ─> B ─> C`. Never a tree.
- A set of items with no flow is a list, not a chart.
- Same word for the same thing on every line. No synonyms.
- ASCII fallback: `-` for `─`, `|` for `│`, `+` for joins, `->` for `─>`, `[ok] [write] [fail] [wait]` for marks. Say so.

do:    `no contacts found  ─> order fails 🟥`
don't: `no contacts → fails ✗ (and logs the reason for later)`
do:    one `─>` column, marks last
don't: marks first, ragged arrows

## rules (this is the "one-shot with best practice")

- LABELS: plain words a stranger reads without asking (see VOICE).
- SYMMETRY: mirror branches. equal box width in a row.
- ALIGN: children hang under parent `┴` / center column.
- DECISION: word + `?` then split. label every branch (yes/no, hit?/miss).
- SIZE: at most 25 lines. bigger → split into 2 charts: coarse topology, then zoom one box. bigger real example of the split: `examples.md` in this skill dir.
- ASCII fallback: target may break unicode/emoji (email, old term, some fonts)? switch to `+ - | v > <`, drop emoji, and SAY which mode you used.

## VERIFY checklist: run before showing

- [ ] every label is plain words a stranger can read (no `RET`, `CE`, `slot`)
- [ ] exactly one entry node at top
- [ ] every arrow touches a box/node (nothing dangles)
- [ ] every decision fork has ALL branches labeled
- [ ] each child's `▼` sits in the same column as its parent's `┬` / `┴`
- [ ] emoji only at terminal leaves; legend if >1 kind
- [ ] every loop draws its return arrow as rails, in addition to any words
- [ ] at most 25 lines, else split into 2 charts
- [ ] mini-monochart: one arrow `─>`, one mark set, marks at line end, one `─>` column, one chart per reply
