#!/bin/sh
# Progress bars from markdown task tables (the source of truth), for a scheduled tick.
#
#   progress.sh [--thread <relay-THREAD.md>] [--commits "<repo>|<ref-glob>|<minutes>"] \
#               "<title>|<tasks.md>|<id-regex>|all|active" ...
#
# Each section reads rows of the table in <tasks.md> whose first cell matches <id-regex>
# (e.g. 'VDS-8[a-j]|VDS-11'). It finds the State column from the table header.
#   all     one bar per row plus a total bar
#   active  only rows in progress, by name; one line when none
# Stage from the State cell: todo/blocked 0, doing/coding 30, partial 45, coded 60, tested 80,
# done/merged 100. Words in the cell decide, so the table must use them.
# --commits (repeatable) fetches <repo> and lists commits on refs matching <ref-glob> (e.g. 'origin/crm-*')
# made in the last <minutes>, so work between stages shows even when no bar moves.
T=""; C=""
while :; do
  case "${1:-}" in
    --thread) T=$2; shift 2 ;;
    --commits) C="$C
$2"; shift 2 ;;
    *) break ;;
  esac
done
[ $# -gt 0 ] || { sed -n '2,12p' "$0"; exit 2; }
python3 - "$T" "$@" <<'PY'
import sys,re
thread,sections=sys.argv[1],sys.argv[2:]
def stage(st):
  s=st.lower()
  if s.startswith('dropped'): return None,'dropped'
  if s.startswith('done') or re.search(r'\bmerged\b',s) and not re.search(r'part \d+ merged',s): return 100,'done'
  if re.search(r'(?<!un)\btested\b',s): return 80,'tested'
  if s.startswith('blocked'): return 0,'blocked'
  if s.startswith('todo'): return 0,'todo'
  if 'partial' in s: return 45,'partial'
  if re.search(r'(?<!un)\bcoded\b',s): return 60,'coded'
  return 30,'doing'
def label(task):
  t=re.sub(r'^(Group \d+:\s*)','',task); t=re.split(r'[;(]',t)[0].strip()
  return (t[:27]+'…') if len(t)>28 else t
for sec in sections:
  title,path,rest=sec.split('|',2)
  rx,mode=rest.rsplit('|',1) if rest.rsplit('|',1)[-1] in ('all','active') else (rest,'all')
  rows=[];state_col=None
  for line in open(path):
    if not line.startswith('|'): continue
    c=[x.strip() for x in line.strip().strip('|').split('|')]
    if state_col is None and 'State' in c: state_col=c.index('State'); continue
    if state_col is not None and re.fullmatch(rx,c[0]) and len(c)>state_col: rows.append((c[0],c[1],c[state_col]))
  if not rows: print(f"{title}: no rows match {rx}\n"); continue
  scored=[(i,t,*stage(s)) for i,t,s in rows]
  if mode=='active':
    live=[r for r in scored if r[3] not in ('todo','blocked','done','dropped')]
    done=sum(1 for r in scored if r[3]=='done')
    if live:
      print(f"{title}  in progress:")
      for i,t,p,l in live: print(f"  {i:<9}{label(t):<29}{l}")
    else: print(f"{title}  nothing in progress ({done} of {len(scored)} done)")
    print(); continue
  live_rows=[r for r in scored if r[2] is not None]
  ov=sum(r[2] for r in live_rows)//len(live_rows) if live_rows else 0
  print(f"{title}  {'█'*(ov//5)}{'░'*(20-ov//5)} {ov}%\n")
  for i,t,p,l in scored:
    if p is None: print(f"  {label(t):<29}{'·'*10}   -   dropped"); continue
    print(f"  {label(t):<29}{'█'*(p//10)}{'░'*(10-p//10)} {p:>3}%  {l}")
  print()
if thread:
  heads=[l.strip() for l in open(thread) if l.startswith('## ')]
  if heads: print('last thread entry:',heads[-1][3:])
PY
printf '%b\n' "$C" | while IFS= read -r spec; do
  [ -n "$spec" ] || continue
  repo=${spec%%|*}; rest=${spec#*|}; glob=${rest%%|*}; mins=${rest##*|}
  git -C "$repo" fetch -q 2>/dev/null
  lines=$(git -C "$repo" log --since="$mins minutes ago" --format='%ct|%cr|%s' $(git -C "$repo" for-each-ref --format='%(refname:short)' "refs/remotes/${glob#refs/remotes/}") 2>/dev/null | sort -t'|' -k1,1rn | awk -F'|' '!seen[$3]++')
  n=$(printf '%s' "$lines" | grep -c . )
  echo; echo "commits in the last $mins min, $(basename "$repo"): $n"
  printf '%s\n' "$lines" | grep . | head -8 | awk -F'|' '{printf "  %-16s %s\n", $2, substr($3,1,70)}'
done
