---
name: rjv-excalidash-wireframes
description: "How-to: draw hand-drawn UI wireframes and journey boards on the user's Excalidraw Plus boards: web and mobile screens in shells from the kit, and product flows where every user-facing step is a screen, laid out as sections and rows. Triggers: wireframe, mockup, screens, mobile screen, web page layout, journey flow, user journey, onboarding flow, sign-up flow, UI kit. Board mechanics (start, push live, never close the tab) belong to rjv-excalidash-drawing; status or code decision charts belong to rjv-decision-flowchart."
---

# Wireframes and journey boards

**Boards are on Excalidraw Plus until the trial ends (about 2026-12-22);
local ExcaliDash is paused.** `rjv-excalidash-drawing` opens with where the
boards are and how to write to them safely. Where this skill says
"push live", follow those rules.

Screens drawn the way the user sketches by hand, and product flows
built from those screens. Board mechanics (health check, picking a
board, pushing live, guardrails, undo) come from
`rjv-excalidash-drawing`; load it too.

**Before any board work, read
`~/Projects/RJVIM/excalidash-kit/notes/README.md`**: how we work, the
boards and where each flow stands.

## Style

Plain Excalidraw, the way the user draws by hand:

| Property | Value |
|---|---|
| Roughness | 1 ("Artist") |
| Stroke width | 2 ("Bold") |
| Font | Excalifont, `fontFamily` 5 |
| Text sizes | 20 for labels, 16 for small text, 28 to 36 for headings |
| Ink, muted, error | `#1e1e1e`, `#868e96`, `#e03131` |
| Fills | `#a5d8ff` primary button, `#e9ecef` selected or muted |

**Use generic names in drawings:** the product is "MF Investor App",
domains are `example.com`, emails `you@example.com`. Never put a real
company or product brand on a board.

**Bind every label inside its box**, the way double-clicking a rectangle
does: the text's `containerId` is the box's id, its width is the box
width minus 10 px, and `verticalAlign` is `middle`. Never lay loose text
over a box. Keep pieces bare: outlines, labels and one fill colour.
Skip shadows, hover states and pixel detail.

`draw_scene` draws roughness 0 in the default font. After a `draw_scene`
pass on a UI board, `update_element` each new element with
`{"roughness":1,"fontFamily":5}`.

## The kit

Everything lives in `~/Projects/RJVIM/excalidash-kit`, a Python project
with no dependencies:

| File | Holds |
|---|---|
| `kit.py` | style constants, primitives (`box`, `text`, `line`, `arrow`), Actions and Form inputs, the push client |
| `components.py` | every other component group, the shells, and `SECTIONS`, the board order |
| `screens.py` | the "investor - signup + login" board, built from the kit |
| `journey.py` | reference journey board: layout plan, geometry check, one live push |
| `live.mjs` | pushes elements live through the MCP's own path; called by `kit.push_live` |

`python3 -I kit.py` rebuilds the "UI Kit" board in the Standards
collection and the user's library panel: about 110 pieces named
`Group / Variant` (`Button / Primary`, `Web / Auth`, `Mobile / Shell`).
Change a style constant and rerun it to restyle every piece.

The shells:

| Shell | Size | Use |
|---|---|---|
| `Mobile / Shell`, `Mobile / Shell with tabs` | 390 x 844 | every investor app screen |
| `Web / App with sidebar`, `Web / App with top bar` | 1200 x 760 | signed-in web app |
| `Web / Guest` | 1200 x 760 | signed-out public pages |
| `Web / Auth` | 1200 x 760 | sign in, sign up, reset |

## Journey flowcharts

A product flow is a **journey flowchart**: one connected flowchart of
the user's journey and what the backend does, where every user-facing
step is drawn as a screen instead of a box. Screens make the discussion
faster than labels do.

| Step | Draw |
|---|---|
| Something the user sees | a screen in its shell (plain, no fill), numbered `6.1`, `6.2` |
| An action the user takes on a screen (taps a tab, radio or link) | an arrow from that screen to the screen it leads to, labelled with the action: "taps Mobile". The entry arrow lands on the default state |
| A path the user picks before any screen | `Flow / User choice`: blue pill (ellipse, fill `#a5d8ff`, stroke `#1971c2`) |
| Something the backend does | `Flow / System step`: violet sharp-cornered box (fill `#d0bfff`, stroke `#6741d9`), a few words |
| A choice the system makes | `Flow / Decision`: orange diamond (fill `#ffd8a8`, stroke `#e8590c`), 2 to 4 words, branches `yes` / `no` |
| Error or alternate state | its own screen on the branch it belongs to |
| A platform setting that changes the flow | a blue pill labelled `Platform: ...`, with a screen on each branch |

Each node type has its own shape and its own colour, so a reader tells
user, backend and system decision apart at a glance. **Every scenario is its own screen**; a sticky note
is only for an open question.

**Number screens `section.step`**: `5.2 Tax status`. Error and
alternate screens keep their step's number (`5.1 PAN error`). Inserting
a step renumbers every later step, caption, heading, map entry and
sticky in the same rebuild.

**A routing decision that is not about one step sits between sections**
as a standalone diamond, never inside a step's section (a KYC route
after Nominees does not belong to Nominees).

Every screen connects to the flow: the happy path runs left to right on
straight arrows, branches leave a diamond on bent right-angle elbows with rounded corners, curved arrows only
from sticky notes, and loops
back are dashed. Never draw a row of disconnected variants (6a, 6b, 6c);
put each state on the branch that leads to it. Add a small legend
(screen, user choice, system step, decision) at the top left.

**A UX flow grows step by step.** When the user dictates a flow live,
some steps start as screens and others as notes, boxes or decisions;
they are converted into screens later, one at a time, when the user
asks. Add each step live beside the last (board is the source, no
script), and record it in the flow's notes file first.

### Layout and build

The reference is `journey.py` in the kit (the "investor - signup +
login" board). Build every journey board the same way:

1. **One script owns the whole board.** Plan the layout in code first,
   then push the full board with `kit.save_board_live`, which swaps all
   elements in one live push. Never patch a journey piece by piece;
   when a change touches the structure, change the script and rebuild.
2. **Sections stacked top to bottom.** A section is one step of the
   journey (or one self-contained part such as sign-up). Each section
   gets a heading at size 80 at its top-left, its own light colour zone,
   and at least 300 px of empty space above and below it.
3. **A section's main row runs left to right.** Fit the whole step on
   one row: the screen, its backend boxes and its decisions.
4. **A decision that breaks off an alternate flow starts a new row in
   the same section**, directly under the main row, starting under the
   decision. Error and alternate screens live on these sub rows; the
   "no" arrow drops straight down to them.
5. **Sections join end to start.** The last node of one section's main
   row arrows into the first node of the next section. Loops back are
   dashed elbows routed through the gaps, never across a screen. A
   shared end screen (Home) is its own section at the bottom.
6. **Check before every push**, in the script: no two screens closer
   than 160 px, no arrow segment through a screen, no arrow crossing
   another arrow where a different route avoids it, and every screen
   has at least one arrow, and no two live elements with the same text
   or the same type and size within 40 px (duplicates). Push only when
   the check passes and print its result. Never read the whole board
   back to verify; the merge reports what it changed.
7. **Make a big board navigable from far out.** Every section background is
   locked and behind everything else, so the user can click, select and
   drag what is inside it. Each section zone is a
   plain rectangle at opacity 30, first in the element list, one colour
   per section, neighbours never the same colour. Never use a frame:
   frames clip the arrows that cross sections. A small board map at the
   top-left lists the sections in order.
8. **The board is shared; a rebuild merges.** `kit.save_board_live`
   pushes only the delta. It keeps every element the user drew, keeps
   any kit element the user moved, edited or deleted (and reports it),
   and changes a kit element only when the user has not touched it.
   Start every run with `kit.py changes` and act on the user's comments.
9. **Draw only what the user said.** Keep the user's notes in a notes
   file beside the board's script and draw from it. Anything the notes
   do not cover is a question sticky, never an invented screen or field.
   While the user is giving notes, record each one and acknowledge it
   in one line; add no proposals or questions of your own built on
   domain assumptions.

Done when the check passes and every screen has an arrow in or out.

## Building screens

1. Pick the shell from the table. A mobile shell's top-bar title is the
   step's own title ("Tax status"), never a generic flow name.
2. For a new board of several screens, write a script beside
   `screens.py` that composes kit builders (`shell`, `button`,
   `input_box`, `otp`, ...), and push it with `kit.save_board` (new board)
   or `kit.save_board_live` (existing board, safe while open). Lay
   screens left to right in flow order with an arrow between each pair
   and a numbered caption above each. Flow arrows are straight (`kit.arrow`).
3. For a change to a board the user has open, use the MCP tools so the
   open tab updates live; restyle as in "Style" above.

Done when every screen sits in its shell, every label is bound, and the
geometry check in `rjv-excalidash-drawing` step 5 passes.

## What a mockup carries

UX mockups exist to settle core logic, functionality and UX writing.
Draw the fields, rules, states, validation and copy; leave out
conveniences that change no logic (amount suggestion chips, promo
banners, decorative charts) unless the user asks for them.
A block that is common or out of scope for the topic (a folio picker on
a SIP card) becomes one greyed-out placeholder box with its name.

## Screen states

A screen drawn in several states comes from one script function
(`card(x, y, state)`), with every value bound to its box (containerId).
Never copy and patch live elements to make a new state: offsets drift,
text leaves its box and the open tab revives stale copies (2026-12-03,
SIP cards). Calendars are built as real grids: month title, weekday
header row, day d at its weekday column and week row.

Before reporting any push, render only the changed region to a PNG and
look at it. Report only when every text sits in its box.

## Zoom callout (magnified detail)

To show what one part of a screen holds (a date picker, a dropdown, a
sheet), draw a zoom callout instead of a new full screen:

1. Outline the part on the screen: thin rounded box, accent colour.
2. Two thin straight lines from that outline's two corners fan out to
   the matching corners of a bigger box placed on the side of the
   screen nearest the zoomed part, as close as it fits (a field near the
   top: right side, top-aligned with the field). Move other screens out
   of the way (stack them down) rather than push the callout far off.
3. The bigger box shows the detail at a readable size, same accent.
4. For pickers, use a concrete "today" stated in the caption and show
   real dates for min and max, never T+n alone.

One callout per screen state; a state that differs only in that part
is still its own screen copy with its own callout.
