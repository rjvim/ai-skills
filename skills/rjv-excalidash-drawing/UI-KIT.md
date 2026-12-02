# UI screens with the hand-drawn kit

The UI branch of [`rjv-excalidash-drawing`](SKILL.md). Read it when the
drawing is a web or mobile screen, a wireframe, or a UI component.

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
| Something the user sees | a screen in its shell, numbered `6.1`, `6.2` |
| Something the backend does | `Flow / System step`: dashed gray box, a few words |
| A choice the system makes | `Flow / Decision`: diamond, 2 to 4 words, branches labelled `yes` / `no` |
| Error or alternate state | its own screen on the branch it belongs to |

Every screen connects to the flow: the happy path runs left to right on
straight arrows, branches leave a diamond on rounded elbows, and loops
back are dashed. Never draw a row of disconnected variants (6a, 6b, 6c);
put each state on the branch that leads to it. Add a small legend
(screen, system step, decision) at the top left.

## Building screens

1. Pick the shell from the table.
2. For a new board of several screens, write a script beside
   `screens.py` that composes kit builders (`shell`, `button`,
   `input_box`, `otp`, ...), and push it with `kit.save_board` (new board)
   or `kit.save_board_live` (existing board, safe while open). Lay
   screens left to right in flow order with an arrow between each pair
   and a numbered caption above each. Flow arrows are straight (`kit.arrow`).
3. For a change to a board the user has open, use the MCP tools so the
   open tab updates live; restyle as in "Style" above.

Done when every screen sits in its shell, every label is bound, and the
geometry check in SKILL.md step 5 passes.
