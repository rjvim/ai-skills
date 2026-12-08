#!/usr/bin/env python3
"""Progress picture (one HTML file) from the same markdown task table progress.sh reads.

  picture.py <tasks.md> <id-regex> <out.html> [--noun "components checked"] [--note "71 gaps found so far"]

Columns, found by header name: first = id, second = name, State = the stage words of progress.sh.
Optional: Who (worker name), Items (comma list of the pieces in the row). Mark an item by itself with
"+" (done) or "~" (ready to check); an unmarked item follows the row's State. With no Items the row is one item.
Prints one line with the counts. Colours are the T3 theme variables, with fallbacks for a plain browser.
"""
import argparse, datetime, html, re

a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
a.add_argument("table"); a.add_argument("ids"); a.add_argument("out")
a.add_argument("--noun", default="done"); a.add_argument("--note", default="")
o = a.parse_args()
KIND = {"done": "Done", "ready": "Ready to check", "doing": "Being worked on", "todo": "Not started"}

def stage(cell):
    s = cell.lower()
    if s.startswith("dropped"): return None
    if s.startswith(("done", "merged")): return "done"
    if re.search(r"(?<!un)\b(tested|coded)\b", s): return "ready"
    return "todo" if s.startswith(("todo", "blocked")) else "doing"

rows, head = [], None
for line in open(o.table, encoding="utf-8"):
    if not line.startswith("|"): head = None; continue
    c = [x.strip() for x in line.strip().strip("|").split("|")]
    if "State" in c: head = c; continue
    if not head or len(c) < len(head) or not re.fullmatch(o.ids, c[0]): continue
    get = lambda k: c[head.index(k)] if k in head else ""
    st = stage(get("State"))
    if st is None: continue
    items = []
    for x in [x.strip() for x in (get("Items") or c[1]).split(",") if x.strip()]:
        items.append((x[1:].strip(), "done" if x[0] == "+" else "ready") if x[0] in "+~" else (x, st))
    rows.append((get("Who") if get("Who") not in ("", "-") else c[0], st, items))
if not rows: raise SystemExit(f"no rows match {o.ids} in {o.table}")

every = [s for _, _, it in rows for _, s in it]
n = {k: every.count(k) for k in KIND}
now = datetime.datetime.now().strftime("%-I:%M %p").lower()
e = html.escape
active = [r for r in rows if r[1] in ("doing", "ready")]
chips = lambda it: "".join(f'<span class="{s}">{e(x)}</span>' for x, s in it)
page = f"""<!doctype html><meta charset="utf-8"><title>Progress</title><style>
:root{{--ink:var(--foreground,#1c1c1f);--soft:var(--muted-foreground,#66666e);--line:var(--border,#d9d9de);--done:var(--success,#10b981);--ready:var(--info,#3b82f6);--doing:var(--warning,#f59e0b);--todo:color-mix(in oklab,var(--ink) 18%,transparent)}}
*{{box-sizing:border-box}}body{{margin:0;font-family:var(--font-sans,system-ui);font-size:14px;line-height:1.45}}
.sub,.key,.who{{color:var(--soft);font-size:13px}}
.big{{font-size:34px;font-weight:650;letter-spacing:-.02em;line-height:1.1;margin:0 0 2px;font-variant-numeric:tabular-nums}}.big small{{font-size:16px;font-weight:500;letter-spacing:0;color:var(--soft)}}
.bar{{display:flex;gap:2px;height:12px;margin:14px 0 10px;border-radius:6px;overflow:hidden}}.bar i{{min-width:0}}
i.done{{background:var(--done)}}i.ready{{background:var(--ready)}}i.doing{{background:var(--doing)}}i.todo{{background:var(--todo)}}
.key{{display:flex;flex-wrap:wrap;gap:6px 18px}}.key b{{color:var(--ink);font-variant-numeric:tabular-nums}}.key i{{display:inline-block;width:9px;height:9px;border-radius:50%;margin-right:6px}}
h2{{font-size:13px;font-weight:600;margin:20px 0 4px}}.row{{display:grid;grid-template-columns:76px 1fr;gap:12px;padding:9px 0;border-top:1px solid var(--line)}}.who{{padding-top:2px;overflow-wrap:anywhere}}
.chips{{display:flex;flex-wrap:wrap;gap:5px}}.chips span{{font-size:13px;padding:1px 9px;border-radius:99px;border:1px solid var(--line)}}
.chips .done{{border-color:var(--done)}}.chips .ready{{border-color:var(--ready)}}.chips .doing{{border:1px dashed var(--doing)}}
.chips .done::before{{content:"✓ ";color:var(--done);font-weight:700}}.chips .ready::before{{content:"● ";color:var(--ready)}}
</style><div class="big">{n['done']} <small>of {len(every)} {e(o.noun)}</small></div><div class="sub">{e(o.note + ' · ' if o.note else '')}{now}</div>
<div class="bar" role="img" aria-label="{', '.join(f'{t}: {n[k]}' for k, t in KIND.items())}">{''.join(f'<i class="{k}" style="flex:{n[k]}"></i>' for k in KIND if n[k])}</div>
<div class="key">{''.join(f'<span><i class="{k}"></i>{t} <b>{n[k]}</b></span>' for k, t in KIND.items())}</div>
{'<h2>Working now</h2>' + ''.join(f'<div class="row"><div class="who">{e(w)}</div><div class="chips">{chips(it)}</div></div>' for w, _, it in active) if active else ''}"""
open(o.out, "w", encoding="utf-8").write(page)
print(f"{now}: {n['done']} of {len(every)} {o.noun}, {n['ready']} ready to check, {n['doing']} being worked on, {n['todo']} not started")
