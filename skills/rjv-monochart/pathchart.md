# pathchart: a user's happy paths, and what can go wrong at each step

Use it before you design a screen or code a feature. It shows what the user does, where it can go wrong, and what the user sees then. A drawing of systems or decisions is a monochart.

## Format

```
 PATH 1  ·  first SIP, mandate not there yet ────────────────

 HAPPY PATH            WHAT CAN GO WRONG   WHAT THEY SEE
 ────────────────────  ──────────────────  ──────────────────
 1 Picks a fund        nothing             -
        │
        v
 2 Types the amount    below the minimum   the minimum, beside
        │                                  the amount box
        v
 3 Approves the        says no, or         "Not approved yet",
   mandate             closes the page     and a way to retry
        │
        v
 4 Places the order    pressed twice       one order, and its
        │                                  status
        v
 5 Sees the status     nothing             -

 PATH 2  ·  next SIP, mandate already there ─────────────────

 HAPPY PATH            WHAT CAN GO WRONG   WHAT THEY SEE
 ────────────────────  ──────────────────  ──────────────────
 1-2 as in path 1
        │
        v
 3 Picks the mandate   its limit is too    the limit, and a
        │              low                 way to add another
        v
 4-5 as in path 1
```

## Rules

- A feature has as many happy paths as it has ways to succeed. Give each one a number and a name that says when it applies. More than 5: split the feature.
- A step is one thing that the user does or sees, in plain words, verb first. Never a system step such as "calls the API".
- Take a bad case only from a step: "what can really go wrong here, for this user?" A bad case that belongs to no step is left out.
- At most 2 bad cases for a step. Many steps have none: write `nothing` and `-`.
- WHAT THEY SEE says what the user reads, and what they can do next. "An error" is not enough.
- Steps that are the same in another path are written once: `1-2 as in path 1`.
- For a feature without a screen, the user is the caller, and the last column is WHAT THEY GET BACK.

## Layout

- At most 62 characters wide. The columns start at 1, 23 and 43.
- The arrow stands under the step, at column 8: `│`, then `v`. When a cell needs a second line and the step doesn't, the text goes on the `│` line.
- One divider for each path: `PATH <n>`, a dot, the name, then `─` to the full width.

## Check before you show it

- [ ] every way to succeed has a path
- [ ] every bad case stands beside a step
- [ ] every bad case ends in something the user can do
- [ ] the columns line up, and no line is wider than 62
