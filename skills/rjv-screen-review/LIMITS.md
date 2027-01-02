# Limits the script checks

Every number is in `scripts/measure.js` (`LIMITS`). This file gives the reason. A report quotes the number and this reason. Change a limit only with a source, in both files.

| Check | Limit | Reason or source |
|---|---|---|
| Space under the last visible thing, at the end of the page | at least 16 px | 16 px is one line of body text. A page measured on 2 Jan 2027 had about 4 px and read as cut off. The last thing is the lowest text, control or picture that is not fixed. A fixed bar along the bottom edge counts as the end of the page. |
| Space at the sides, text and controls against the page edges | at least 16 px each side | Material 3 compact-window margin. The right edge is the page width without the scrollbar. |
| Text cut off | 0 items | Text is cut when an ancestor that hides overflow is smaller than the text, or the text sits outside the page edge. 1 px of play for rounding. A `text-overflow: ellipsis` that is cutting shows as LOOK: a person decides if the full text is reachable. |
| Text overlapping | 0 pairs | Two text lines overlap by more than 2 px in both directions. Fixed chrome is left out: content under a fixed bar is normal, and the space-under check covers it. |
| Sideways scroll | 0 px | The page is wider than the window. The script names the elements that reach furthest. |
| Tap size, smallest side | at least 44 px under 768 px wide, 40 px from 768 px | 44 px: Apple Human Interface Guidelines, as in `emil-touch-and-accessibility`. 40 px on desktop: `emil-ui-polish`. A link inside a sentence is exempt (WCAG 2.5.8). A small control passes when a pseudo-element extends its hit area to the limit. |
| Main button in the first view | fully inside the window, nothing over it | Nine points on the button are hit-tested, the same three checks as in `rjv-viewport-targets`. Only for a composed screen (sign-in, a step, a dialog). `--scrolls` skips it for a page meant to scroll. |
| Same edges: title, fields, button | left edges, or centres, within 1 px | A mixed edge reads as a mistake. Both measures are printed; the smaller decides. |
| Content group against today's page | same place (top, centre, fills), centre moved at most 5% of the height | The group is everything in the page that is not fixed and not in a header, nav or footer. `centre` means its middle is within 8% of the window's middle. The 5% is a chosen limit: a move of 31% (centre to top) was the fault that started this skill. |
| Meta viewport | `width=device-width`, zoom allowed | Without it a phone lays the page out at 980 px. `user-scalable=no` and `maximum-scale=1` fail low-vision users (`emil-mobile-native`, hard rule 4). |
| Windows scrollbar | 15 px | From the `rjv-viewport-targets` matrix: a 1366 window gives a 1351 page. It is not stated there whether those 15 px are the scrollbar, so `--windows` takes 15 px off the given width when the page scrolls. That is the worst case. |

What the script cannot see: colour and contrast, spacing that is wrong but above the limits, a missing picture, wrong copy, motion, and anything in a cross-origin iframe. The safe area and the keyboard need an emulator.
