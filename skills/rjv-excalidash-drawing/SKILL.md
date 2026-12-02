---
name: rjv-excalidash-drawing
description: "How-to: draw free-form diagrams on the local ExcaliDash board (excalidash.test) through the excalidash MCP: placed boxes, sticky notes, callouts, annotations and arrows, checked by geometry. Triggers: excalidash, excalidraw, whiteboard, draw it on the board, sketch this, sticky notes, annotate the diagram, open or import an .excalidraw file. Text diagrams for a terminal, README or chat belong to rjv-monochart."
---

# Free drawing on ExcaliDash

The user draws with you on one live board. You place every shape
yourself with `draw_scene`, so the drawing can hold sticky notes,
callouts and loose annotations that no auto-layout produces.
**Use `draw_mermaid` or `draw_graph` only when the user asks for
Mermaid or an auto-laid-out graph.**

The board is ExcaliDash, self-hosted on the user's Mac:

| Thing | Where |
|---|---|
| Board in the browser | `https://excalidash.test` |
| App folder, `start.sh`, `stop.sh` | `~/Projects/RJVIM/excalidash` |
| Login | the user's own account; the MCP signs in as the user, so every board is theirs and needs no sharing |

When the drawing is a web or mobile screen, a wireframe or a UI
component, read [`UI-KIT.md`](UI-KIT.md): the hand-drawn style, the kit
of about 110 pieces and the web and mobile shells.

## 1. Board up

Run `curl -sk -o /dev/null -w '%{http_code}' https://excalidash.test/api/health`.
Anything but 200: ask the user to run `./start.sh` in the app folder
(there is no login service; it stops on reboot).

Done when health returns 200.

## 2. Pick the board

- New drawing: `create_board` with a name in the user's words.
- Existing drawing: `list_boards`, then `read_board`.
- A `.excalidraw` file from disk: run `scripts/import-excalidraw.sh <file> '<name>'`.
  The MCP has no import tool. The open-source editor has no sticky
  note element, so the script turns excalidraw.com's `stickynote`
  elements into filled, rounded rectangles with their text centred.

Open it for the user: `open -a "Google Chrome" <board url>`.

Done when the user has the board open and you hold its id.

## 3. Plan on a grid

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
| Sticky note | `rect note-zbf 760,120 200x200 color=gray fill=yellow 'Ask Cybrilla about ZBF'`: square, yellow for questions, pink for risks, green for decisions |
| Callout | `text call-1 x,y size=16 color=gray '...'` plus a dashed manual arrow to the target: `arrow call-1-a x1,y1 -> x2,y2 style=dashed color=gray` |
| Link between shapes | `arrow flow-a1 0,0 -> 0,0 from=flow-pan to=flow-ok color=gray 'yes'`: label 1 to 3 words |
| Zone frame | a large `rect`, then `update_element` with `{"strokeStyle":"dashed","backgroundColor":"transparent"}` |
| Title | `text title 80,40 size=28 color=black '...'` |

`draw_scene` draws clean lines. For a hand-drawn look, `update_element`
each shape with `{"roughness":1}`; for a tilted sticky note add
`{"angle":0.04}`.

**Never use `mode=wipe` unless the user asks for an empty board.** It
deletes the user's hand-drawn work with yours.

**Never write a board through the REST API while it is open in a
browser tab.** The open tab saves its old copy back and the board ends
up with both versions drawn on top of each other. Edit open boards only
through the MCP tools, which update every open tab live. Push a
generated board by script only when its tab is closed. Never close a tab
the user is reviewing; ask first.

Done when every planned shape for the zone is on the board.

## 5. Check the geometry

The user has the board open and is your eyes. Do not call
`export_png` unless the user asks for an image; rendering is slow.

After every pass, `read_board` and check the numbers:

- no two shape boxes overlap, and no arrow crosses an unrelated shape;
- every label is at most 24 characters per 200 px of shape width;
- zones keep their 120 px gaps.

Fix each failure with `update_element` (move or resize) or
`delete_elements`. Then tell the user what you drew and where, in one
line, so they can look.

Done when the geometry passes all three checks and the user has been
told where to look.

## 6. Iterate with the user

The user edits the same board between your turns. Call `read_board`
before every change and work from what is there. Move or restyle the
user's hand-drawn elements only when they ask. `mode=replace` removes
only elements this server drew before, so redraw a zone with it, never
with `wipe`.

Done when the change the user asked for is on the board and passes
step 5.
