---
name: rjv-excalidash-drawing
description: "How-to: draw free-form diagrams on the user's Excalidraw Plus boards (the local ExcaliDash board is paused): placed boxes, sticky notes, callouts, annotations and arrows, checked by geometry. Triggers: excalidash, excalidraw, Excalidraw Plus, whiteboard, draw it on the board, sketch this, sticky notes, annotate the diagram, open or import an .excalidraw file. Screens, wireframes and journey boards belong to rjv-excalidash-wireframes; status or code decision charts to rjv-decision-flowchart; text diagrams for a terminal, README or chat to rjv-monochart."
---

# Free drawing on Excalidraw

## Where the boards are: Excalidraw Plus, for the trial

From 2026-12-08 until the trial ends (about 2026-12-22), every board is on
Excalidraw Plus. **Never start local ExcaliDash, push to it or edit its
boards until the user says so.** When the trial ends, ask the user
whether to stay on Plus before drawing anything.

| Thing | Where |
|---|---|
| Board links | the table in `~/Projects/RJVIM/excalidash-kit/notes/README.md` |
| MCP server | `excalidraw` (`https://api.excalidraw.com/api/v1/mcp`) |
| REST API | `https://api.excalidraw.com/api/v1`, bearer key |
| Key | `~/.excalidraw-plus-key`; never print it, commit it or pass it as a command argument |

Rules for Plus, measured 2026-12-08:

- **Change a board with PATCH on its content, sending only the changed
  elements.** Raise each one's `version`, set a new `versionNonce` and
  `updated`. The higher version wins and unsent elements stay. The change
  shows up in the user's open tab without a refresh.
- **Never PUT content to a board the user has drawn on.** PUT replaces
  the whole board and drops what it does not list. Use it only to fill a
  board you just created.
- Delete by sending the element with `isDeleted: true` and a higher version.
- Plus replaces ids that are not its own 21-character kind, so a kit id
  lives in `customData.kitId`. Match on that.
- Every element needs an `index` string. Bound text and bound arrows must
  point back at their box, or the whole write is refused with a 400.
- A write takes about 3 s on a 900-element board. Batch a change into one PATCH.
- Save the board's content to a local file before the first write of a
  session. Plus has no documented restore endpoint.
- Where the rest of this skill says `excalidash` MCP, `live.mjs`,
  `excalidash.test`, `start.sh`, `board_history` or `import-excalidraw.sh`,
  that is the paused local setup. The kit's board scripts and `kit.py
  changes|sync|patch|undo|restore` save to Plus; the README lists the few
  that do not yet.

The drawing rules below (grid, arrows, notes, colours, checks, keeping
the user's edits) apply on Plus unchanged.

## How we draw

The user draws with you on one live board. You place every shape
yourself with `draw_scene`, so the drawing can hold sticky notes,
callouts and loose annotations that no auto-layout produces.
**Use `draw_mermaid` or `draw_graph` only when the user asks for
Mermaid or an auto-laid-out graph.**

**Drawing passes run on a cheap model.** The lead model decides what
to draw; a Sonnet subagent (layout and screens) or Haiku subagent
(restyles, bulk kit edits) does the drawing, briefed with this skill.
The lead edits directly only for a one-element fix.

The paused local setup is ExcaliDash, self-hosted on the user's Mac:

| Thing | Where |
|---|---|
| Board in the browser | `https://excalidash.test` |
| App folder, `start.sh`, `stop.sh` | `~/Projects/RJVIM/excalidash` |
| Login | the user's own account; the MCP signs in as the user, so every board is theirs and needs no sharing |

**When the drawing is a web or mobile screen, a wireframe, a UI
component or a product journey, load `rjv-excalidash-wireframes`** for
the hand-drawn style, the kit, the shells and journey boards.

**Before any board or flow work, read
`~/Projects/RJVIM/excalidash-kit/notes/README.md`**: how we work, the
boards and where each flow stands. Update it, and the flow's notes file,
as decisions land.

**A decision flowchart** (an answer that branches by a field's value
into outcome groups, like PAN readiness) is planned with
`rjv-decision-flowchart` step 1, then drawn here in its top-to-bottom
shape: gate, steps row, key bar, value branches, grouped outcome boxes.
Journey boards with screens follow `rjv-excalidash-wireframes` instead.

**Never read a whole board without the user's permission.** No
`read_board`, `kit.bounds` or full element fetch unless the user says
so. To learn what changed, run `python3 -I kit.py changes <board-id>`
in `~/Projects/RJVIM/excalidash-kit`: it compares the board's version
with the last one seen and, only when it moved, lists the elements
that changed (the user's comments, moves, edits and deletes).

**The board is shared.** The user works on it alone between your turns.
Keep every element they add, move, edit or delete; change only what the
user asks for. Pushes go through `kit.save_board_live`, which merges:
it sends only the delta and never overwrites an element the user touched.

**A board built by a script is changed only through its script.** Never
use the MCP drawing tools (`draw_scene`, `update_element`,
`delete_elements`) on it: the script would fall out of date and the
merge would treat your edit as the user's. Change the script or the
board's notes file, then push. MCP drawing tools are for boards that
have no script.

## 1. Board up

On Plus: list the `excalidraw` MCP's scenes, or GET `/scenes` with the
key. Done when the board is in the list.

Local ExcaliDash, only after the user un-pauses it: run `curl -sk -o /dev/null -w '%{http_code}' https://excalidash.test/api/health`.
Anything but 200: ask the user to run `./start.sh` in the app folder
(there is no login service; it stops on reboot).

Done when health returns 200.

## 2. Pick the board

- On Plus: a new drawing is `create_scene` with a name in the user's words;
  an existing one is in the README's table. The rest of this list is local.
- New drawing: `create_board` with a name in the user's words.
- Existing drawing: `list_boards` for its id, then `kit.py changes`.
- A `.excalidraw` file from disk: run `scripts/import-excalidraw.sh <file> '<name>'`.
  The MCP has no import tool. The open-source editor has no sticky
  note element, so the script turns excalidraw.com's `stickynote`
  elements into filled, rounded rectangles with their text centred.

Open it for the user: `open -a "Google Chrome" <board url>`.

Done when the user has the board open and you hold its id.

## 3. Plan on a grid

Find empty space from the board's own script (its layout plan knows
every box it drew) plus `kit.py changes` for what the user added. Ask
before reading the whole board. New work goes in empty
space: start new zones 200 px right of that box's right edge, or 200 px
below its bottom. Move or redraw existing elements only when the user
asks.

Write the plan before the first shape, as `#` comment lines at the
top of the first scene. The grid unit is 40 px; every x, y, width and
height is a multiple of 40.

1. Split the canvas into zones, one per idea (a flow, a legend, a
   notes column). Give each zone a bounding box and leave 120 px
   between zones.
2. Inside a zone, place shapes on a 240 px column pitch and a 160 px
   row pitch. That leaves at least 40 px around a 200x80 box.
3. Pick at most 4 colours and give each one meaning (a layer, an
   owner, a state). Red means failure or risk, nothing else.

Done when every zone has a box and every planned shape has
coordinates that fall inside its zone.

## 4. Draw one zone per pass

One `draw_scene` call per zone, `mode=append`. Element ids are
`<zone>-<thing>` (`flow-pan`, `note-zbf`), unique on the board, so
`update_element` and `delete_elements` reach them later.

| Want | Draw |
|---|---|
| Step or system | `rect flow-pan 80,120 200x80 color=blue fill=blue 'PAN check'` |
| Decision | `diamond flow-ok 360,120 240x120 color=orange fill=orange 'Valid?'`: 2 or 3 words, 1.6x the width of a rect |
| Sticky note | kit `sticky(x, y, text, kind)`, library `Note / <Kind>`: a 200 px square, no outline, slight tilt, text bound inside |
| Annotation | kit `annotate(x, y, text, target_x, target_y, kind)`, library `Annotation / <Kind>`: loose text plus a bent arrow, both in the kind's colour |
| Flow between screens or steps | kit `arrow(...)`, library `Arrow / Straight`: straight |
| Decision branch | kit `elbow_arrow(...)`, library `Arrow / Decision`: straight segments with right-angle bends and soft, rounded corners (never sharp, never one long curve); label `yes` / `no` or 1 to 3 words |
| Annotation pointer | kit `bent_arrow(...)`, library `Arrow / Curved`: curved, in the note kind's colour; the only curved arrow, used only from a sticky note |
| Zone frame | a large `rect`, then `update_element` with `{"strokeStyle":"dashed","backgroundColor":"transparent"}` |
| Title | `text title 80,40 size=28 color=black '...'` |

**Pick the arrow by its job:** straight for flow, a bent elbow (right angles with rounded corners) for a
decision branch, curved only for annotations (an arrow tying a sticky
note to what it is about). Every flowchart, journey board and UX flow
uses straight and bent arrows only; a curved arrow anywhere else is a
bug. `draw_scene` only draws
straight arrows, so draw elbows, curves, sticky notes and annotations
with the kit and push them live: `kit.push_live(board_id, elements)` in
`~/Projects/RJVIM/excalidash-kit` (it goes through `live.mjs`, which uses
the MCP's own live path, so open tabs update). `draw_scene` draws clean
lines; restyle what it draws with `update_element`
`{"roughness":1,"fontFamily":5}`.

Note kinds, one colour each, never mixed on one note:

| Kind | Sticky fill | Annotation and arrow colour |
|---|---|---|
| question | yellow `#ffec99` | orange `#f08c00` |
| risk | pink `#ffc9c9` | red `#e03131` |
| decision | green `#b2f2bb` | green `#2f9e44` |
| info | blue `#a5d8ff` | blue `#1971c2` |

**Rounded bends on Plus** (Rajiv, 2026-12-08: "rounded and softer.. not
sharp"): set `elbowed: true` on the arrow. Plus then picks its own route,
which can cross notes, so in a second update send `x`, `y`, `points` and
`fixedSegments` (`{index, start, end}` for each middle segment, where
`index` is the segment's end point) to hold it in the gaps between boxes.
The kit's `elbow_arrow` still draws sharp corners; change it there before
the next kit board is drawn.

**Never use `mode=wipe` unless the user asks for an empty board.** It
deletes the user's hand-drawn work with yours.

**Never write a board through the REST API while it is open in a
browser tab.** The open tab saves its old copy back and the board ends
up with both versions drawn on top of each other. Edit open boards only
through the MCP tools or `kit.push_live` / `kit.save_board_live`, which
update every open tab live. Never close a tab the user is reviewing.

Done when every planned shape for the zone is on the board.

## 5. Check the geometry

The user has the board open and is your eyes. Do not call
`export_png` unless the user asks for an image; rendering is slow.

Check the numbers on the elements you are about to push, before the
push (the board's script runs this check):

- no two shape boxes overlap, and no arrow crosses an unrelated shape;
- every label is at most 24 characters per 200 px of shape width;
- zones keep their 120 px gaps.

Fix each failure with `update_element` (move or resize) or
`delete_elements`. Then tell the user what you drew and where, in one
line, so they can look.

Done when the geometry passes all three checks and the user has been
told where to look.

## Undo

The user undoes their own edits with Cmd+Z in the browser. To undo
yours, `board_history` lists the board's snapshots and
`restore_version` brings one back; tell the user which snapshot and
when it was taken before restoring.

## 6. Iterate with the user

The user edits the same board between your turns. Run `kit.py changes`
before every change, read the user's comments it lists, and work from
them. Move or restyle the
user's hand-drawn elements only when they ask. `mode=replace` removes
only elements this server drew before, so redraw a zone with it, never
with `wipe`.

Done when the change the user asked for is on the board and passes
step 5.
