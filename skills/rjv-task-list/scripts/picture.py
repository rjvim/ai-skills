#!/usr/bin/env python3
"""Draw one job from a Beads list as an HTML page for T3 Code.

  picture.py <epic id> <out.html>      run it inside the repo; it only reads the list

Prints one line with the counts. Colours are T3 theme variables, with fallbacks for a plain browser.
"""
import html, json, re, subprocess, sys

if len(sys.argv) != 3: raise SystemExit(__doc__)
epic, out = sys.argv[1:]
p = subprocess.run(["bd", "--readonly", "list", "--all", "--limit", "0", "--json"], capture_output=True, text=True)
if p.returncode: raise SystemExit(p.stderr.strip() or "bd list failed")
rows = {r["id"]: r for r in json.loads(p.stdout or "[]")}
if epic not in rows: raise SystemExit(f"no task {epic} in this list")

def under(r):
    seen = set()
    while r and r["id"] not in seen:
        seen.add(r["id"])
        if r.get("parent") == epic: return True
        r = rows.get(r.get("parent"))
    return False

parents = {r.get("parent") for r in rows.values()}
tasks = [r for r in rows.values() if under(r) and not (r["issue_type"] == "epic" and r["id"] in parents)]
tasks.sort(key=lambda r: [int(x) for x in re.findall(r"\.(\d+)", r["id"])])
if not tasks: raise SystemExit(f"{epic} has no tasks yet")

name = lambda i: i[len(epic) + 1:] if i.startswith(epic + ".") else i
def waits(r):
    return [d["depends_on_id"] for d in r.get("dependencies") or []
            if d["type"] == "blocks" and rows.get(d["depends_on_id"], {}).get("status") != "closed"]
def group(r):
    if r["status"] == "closed": return "Done"
    if r["status"] == "blocked": return "Needs an answer"
    if r["status"] == "deferred": return "Later"
    if r["status"] == "in_progress": return "Working"
    return "Waiting" if waits(r) else "Ready to start"

COLOUR = {"Needs an answer": "var(--destructive,#dc2626)", "Working": "var(--info,#2563eb)",
          "Ready to start": "var(--foreground,#222)", "Waiting": "var(--warning,#d97706)",
          "Later": "var(--border,#bbb)", "Done": "var(--success,#16a34a)"}
by = {g: [r for r in tasks if group(r) == g] for g in COLOUR}
e = lambda s: html.escape(str(s))
def note(r, g):
    if g == "Done": return r.get("close_reason") or ""
    if g == "Needs an answer":
        q = subprocess.run(["bd", "--readonly", "comments", r["id"], "--json"], capture_output=True, text=True)
        said = json.loads(q.stdout or "[]") if q.returncode == 0 else []
        if said: return said[-1].get("text", "").strip()
    w = waits(r)
    return "waits for " + ", ".join(f'{name(i)} {rows[i]["title"]}' if i in rows else i for i in w) if w else ""

order = ["Done"] + [g for g in COLOUR if g != "Done"]
bar = "".join(f'<i style="flex:{len(by[g])};background:{COLOUR[g]}"></i>' for g in order if by[g])
body = ""
for g, c in COLOUR.items():
    if not by[g]: continue
    body += f'<h2><b style="background:{c}"></b>{g} <span>{len(by[g])}</span></h2>'
    for r in by[g]:
        n = note(r, g)
        n = f'<span class="s">{e(n)}</span>' if n else ""
        body += (f'<div class="r"><span class="id">{e(name(r["id"]))}</span><span>{e(r["title"])}{n}</span>'
                 f'<span class="w">{e(r.get("assignee") or "nobody yet")}</span></div>')
page = f'''<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width"><style>
body{{margin:0;font:14px/1.45 var(--font-sans,system-ui);color:var(--foreground,#222)}}
.top{{display:flex;justify-content:space-between;align-items:baseline;gap:12px;flex-wrap:wrap}}
h1{{font-size:16px;font-weight:600;margin:0}}.m,.s,.w,.id,h2 span{{color:var(--muted-foreground,#666)}}.m{{font-size:13px}}
.bar{{display:flex;gap:2px;height:8px;margin:12px 0 4px;border-radius:4px;overflow:hidden}}
h2{{font-size:13px;font-weight:600;margin:18px 0 2px;display:flex;align-items:center;gap:8px}}
h2 b{{width:8px;height:8px;border-radius:50%}}h2 span{{font-weight:400}}
.r{{display:grid;grid-template-columns:minmax(20px,auto) 1fr auto;gap:10px;padding:8px 0;border-top:1px solid var(--border,#ddd);align-items:baseline}}
.id{{font:12px var(--font-mono,monospace)}}.w{{font-size:12px;text-align:right}}
.s{{font-size:12px;overflow-wrap:anywhere;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}}</style>
<div class="top"><h1>{e(rows[epic]["title"])}</h1><span class="m">{len(by["Done"])} of {len(tasks)} done</span></div>
<div class="bar">{bar}</div>{body}'''
with open(out, "w", encoding="utf-8") as f: f.write(page)
print(f'{rows[epic]["title"]}: ' + ", ".join(f"{len(v)} {k.lower()}" for k, v in by.items() if v))
