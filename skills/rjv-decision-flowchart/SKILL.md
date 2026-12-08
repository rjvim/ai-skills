---
name: rjv-decision-flowchart
description: "How-to: draw a decision flowchart as a one-page PDF: an API or process answer branches by a field's value, then by a sub-field, into labelled groups that each end in one outcome. Use for 'what we do for each status/code' notes, capability notes from vendor docs, decision flowchart, flowchart PDF, branch by status. Text diagrams for chat or a README belong to rjv-monochart; the shared whiteboard belongs to rjv-excalidash-drawing."
---

# Decision flowchart

One page that answers: for each value this thing can return, what do we do?
Shape, top to bottom:

```
gate (optional) ─ no ─> stop box
  │ yes
steps in a row (create ─> accepted ⟲ ─> completed)
  │
key bar: field name
  ├─ value ──────────────────────────> outcome
  └─ value ─> sub-key
                ├─ GROUP LABEL: value, value ─> one outcome box
                └─ GROUP LABEL: value ───────> one outcome box
```

`scripts/build.py` draws it from a JSON spec. `examples/pan-readiness.json` is
a full spec; copy it as the starting point.

## 1. Plan

Write down, before any drawing:

1. The source: the vendor doc page or the code that defines the answers. Read
   it in full. Every field and value must come from it.
2. The key: the exact field name as the source spells it (`readiness.status`).
   The branches are its values.
3. For a value that carries a second field, the sub-key (`readiness.code`) and
   every one of its values. The list is exhaustive: count the source's values
   and match the count.
4. The outcome for each value, in the reader's words ("Fresh KYC form").
   Values with the same outcome form one group; the group label names the
   action ("Modify KYC", "Retry").
5. Values seen in practice but missing from the docs: one group, `dashed: true`,
   labelled "Seen from <vendor>, not in the docs".

**Keep it a capability note.** Show only the source's fields and the outcomes.
Leave out app internals (screens, caching, retries counts, our own synthetic
codes) unless the user asks for them.

Done when every source value is assigned to exactly one outcome.

## 2. Draw

1. Copy `examples/pan-readiness.json`, then fill: `eyebrow`, `title`,
   `intro` (2 to 3 sentences: what we call, what comes back, what it leads to),
   `source` (where the values come from), optional `gate`, `steps`, `key`,
   `branches`.
2. A branch is `{value, tone, outcome:{text, tone}}` or
   `{value, tone, subkey, groups:[{label, tone, outcome, values:[[value, gloss]], dashed}]}`.
3. Tones: `good` green, `blue`, `violet`, `amber` (wait, retry), `grey` (stop),
   `bad` red, `ghost` (dashed group). Glosses are 4 words at most.
4. Run: `python3 -I scripts/build.py spec.json ~/Downloads/<name>.pdf`.
   The HTML lands next to the PDF.

Done when the PDF is written.

## 3. Verify

Render page 1 to an image (`pdftoppm -r 70 -png out.pdf check`) and look:

- [ ] exactly 1 page; nothing cut off at the bottom
- [ ] every arrow has a visible line before its head
- [ ] flow arrows are straight or bent at right angles; curved only from a sticky note
- [ ] no text spills out of a box (outcome text at most 26 characters)
- [ ] every value from the plan is on the page, each once
- [ ] key and sub-key names match the source's spelling

Too tall: lower `row_height` (default 31) or `group_gap` (default 13) in the
spec. Then open the PDF for the user (`open <pdf>`) and give its path.

Done when every box is ticked.

## Same chart on the whiteboard

Plan with step 1, then draw it on Excalidraw Plus with rjv-excalidash-drawing,
keeping the same top-to-bottom shape.
