#!/bin/sh
# Usage: watch-thread.sh <thread-file> <me> [max-lines]
# Run under the Monitor tool (Claude Code) or as a background command (Codex).
# Every 20 s, prints each new entry by someone other than <me>, body included (first max-lines lines, default 15),
# so the reader never opens the thread file. Counts entry headers seen in <thread-file>.seen-<me>, so a re-armed
# watcher reports entries written while it was down, two entries with the same number are both reported, and a
# rotated (shorter) thread resets the count instead of going silent.
F="$1"; ME="$2"; MAX="${3:-15}"
[ -n "$F" ] && [ -n "$ME" ] || { echo "usage: watch-thread.sh <thread-file> <me> [max-lines]" >&2; exit 2; }
S="$F.seen-$ME"
count() { grep -c '^## [0-9]' "$F" 2>/dev/null || echo 0; }
[ -s "$S" ] || count > "$S"
while true; do
  seen=$(cat "$S"); n=$(count)
  [ "$n" -lt "$seen" ] && { echo "$n" > "$S"; seen=$n; }
  if [ "$n" -gt "$seen" ]; then
    awk -v seen="$seen" -v me="$ME" -v max="$MAX" '
      /^## [0-9]+ / { i++; show = (i>seen && index($0, "· " me " ·")==0); k=0; num=$2; if (show) print; next }
      show { k++; if (k<=max) print; else if (k==max+1) print "  [... more: awk \x27/^## " num " /{p=1} p\x27 the thread]" }
    ' "$F"
    echo "$n" > "$S"
  fi
  sleep 20
done
