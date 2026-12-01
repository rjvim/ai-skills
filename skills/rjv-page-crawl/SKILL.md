---
name: rjv-page-crawl
description: "How-to: crawl a signed-in web app's read-only pages (reports, tables, detail pages, tabs) into a named high-DPI screenshot catalogue. Uses rjv-hidpi-fullpage for each capture. Triggers: screenshot every page, capture all reports, catalogue this app, crawl app pages."
---

# Crawling an app for reading pages

Use this when asked to catalogue every page, report or table of an app.

## Mechanisms

- **Page capture**: `rjv-hidpi-fullpage` (`capture.sh` at 2x viewport scale).
- **Browser driving**: `agent-browser` + `rjv-agent-browser-notes`.

## Read-only rules (absolute)

- **Never fill or submit a form.** No typing into inputs, no saving,
  deleting, uploading, sending email or SMS, placing orders, or changing
  settings.
- **Allowed:** open links and menu items, click tabs, and click view,
  show, filter, sort, pagination and expand controls with the values
  already offered on the page.
- **Popups:** click "Don't Show Again" when offered, otherwise Close.
- **Skip form-only pages** (create, edit, upload, settings).
- **Follow deeper links:** row links in tables open detail pages; capture
  one page of each kind (for example one customer and one order), plus
  every tab inside it.
- **Never log out.** If the session expires, sign in again the same way.

## Naming and catalogue

- File name: `<menu>--<page>[--<tab>].png` in lowercase words joined by
  hyphens (for example `aum--scheme-wise--equity.png`).
- Keep a running list of every page visited, its URL, its file name, and
  pages skipped with the reason.
- **Very tall pages:** if `capture.sh` exits `3`, keep the image and note
  in the list that the page is cut off at that height.

Done when every reachable read-only page and tab is captured, inspected
per `rjv-hidpi-fullpage`, and logged in the running list.
