#!/bin/bash
# relay-opencode.sh: the lead's one command for talking to an opencode worker.
# It compacts the session before every new item, so compaction cannot be forgotten.
#
#   relay-opencode.sh find   <THREAD.md>                          print the worker's session id
#   relay-opencode.sh status <session-id>                         idle | running
#   relay-opencode.sh post   <THREAD.md> <session-id> <file|-> [--no-compact]
#       1. wait until the session is idle (at most 15 min, then go on)
#       2. compact it (session.compact) and wait until it is idle again
#       3. append the entry to THREAD.md with the next number and the real time
#       4. nudge the session (nudge-opencode.sh): "read entry N and continue"
#
# Session matching lives in nudge-opencode.sh only (thread folder name in the title).
# Works for foreground workers too: a session opened in the opencode TUI lives on the
# background server (`opencode serve --service`). Not for `opencode --standalone`.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
MAX_WAIT=900

die() { echo "relay-opencode: $*" >&2; exit 1; }
status() { if opencode api session.active 2>/dev/null | grep -q "\"$1\""; then echo running; else echo idle; fi; }
wait_idle() { # $1 session id, $2 max seconds
  local s=0
  while [ "$(status "$1")" = running ] && [ "$s" -lt "$2" ]; do sleep 5; s=$((s+5)); done
  [ "$(status "$1")" = idle ]
}

cmd=${1:-}; shift || true
case "$cmd" in
  find) "$HERE/nudge-opencode.sh" --find "${1:?thread path}" ;;
  status) status "${1:?session id}" ;;
  post)
    t=${1:?thread path}; sid=${2:?session id}; src=${3:?entry file or -}; opt=${4:-}
    [ -f "$t" ] || die "no thread file $t"
    t="$(cd "$(dirname "$t")" && pwd)/$(basename "$t")"
    if [ "$src" = - ]; then body=$(cat); else body=$(cat "$src"); fi
    [ -n "$body" ] || die "empty entry"
    start=$(date +%s)
    wait_idle "$sid" "$MAX_WAIT" || echo "relay-opencode: still running after 15 min, going on" >&2
    if [ "$opt" != --no-compact ]; then
      opencode api session.compact --param "sessionID=$sid" -d '{}' >/dev/null
      sleep 3
      wait_idle "$sid" "$MAX_WAIT" || die "compaction still running after 15 min; entry not posted"
      echo "compacted in $(( $(date +%s) - start ))s"
    fi
    last=$(grep -oE '^## [0-9]+' "$t" | awk '{print $2}' | sort -n | tail -1 || true)
    n=$(( ${last:-0} + 1 ))
    printf '\n## %s · lead · %s\n%s\n' "$n" "$(date '+%Y-%m-%d %H:%M')" "$body" >> "$t"
    "$HERE/nudge-opencode.sh" "$t" "$n" "$sid" | grep -q '"delivery"' || die "entry $n posted but nudge failed; run nudge-opencode.sh $t $n $sid"
    echo "posted entry $n, nudged $sid" ;;
  *) sed -n 2,14p "$0"; exit 2 ;;
esac
