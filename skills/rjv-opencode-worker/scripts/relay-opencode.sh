#!/bin/bash
# relay-opencode.sh: the lead's one command for talking to an opencode worker.
# It compacts the session before every new item, so compaction cannot be forgotten.
#
#   relay-opencode.sh find   <THREAD.md>                          print the worker's session id
#   relay-opencode.sh status <session-id>                         idle | running; fails when opencode cannot be reached
#   relay-opencode.sh post   <THREAD.md> <session-id> <file|-> [--no-compact]
#       1. wait until the session is idle; still running after 15 min: stop, nothing compacted or posted
#          (--no-compact posts anyway)
#       2. compact it (session.compact) and wait until it is idle again
#       3. append the entry to THREAD.md with the next number and the real time
#       4. nudge the session (nudge-opencode.sh): "read entry N and continue"
#
# Can take 30 min: run it as a background command. Session matching lives in nudge-opencode.sh only.
# Works for foreground workers too: a session opened in the opencode TUI lives on the
# background server (`opencode serve --service`). Not for `opencode --standalone`.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
MAX_WAIT=900

die() { echo "relay-opencode: $*" >&2; exit 1; }
status() { # an API error is never "idle"
  local out
  out=$(opencode api session.active) || return 1
  case "$out" in
    *"\"$1\""*) echo running ;;
    *'"data"'*) echo idle ;;
    *) return 1 ;;
  esac
}
wait_idle() { # $1 session id, $2 max seconds; 0 idle, 1 still running, exits when opencode cannot be reached
  local s=0 st
  while :; do
    st=$(status "$1") || die "cannot read session.active from opencode; entry not posted"
    [ "$st" = idle ] && return 0
    [ "$s" -lt "$2" ] || return 1
    sleep 5; s=$((s+5))
  done
}

cmd=${1:-}; shift || true
case "$cmd" in
  find) "$HERE/nudge-opencode.sh" --find "${1:?thread path}" ;;
  status) status "${1:?session id}" || die "cannot read session.active from opencode" ;;
  post)
    t=${1:?thread path}; sid=${2:?session id}; src=${3:?entry file or -}; opt=${4:-}
    case "$opt" in ''|--no-compact) ;; *) die "unknown option $opt" ;; esac
    [ -f "$t" ] || die "no thread file $t"
    t="$(cd "$(dirname "$t")" && pwd)/$(basename "$t")"
    if [ "$src" = - ]; then body=$(cat); else body=$(cat "$src"); fi
    [ -n "$body" ] || die "empty entry"
    if printf '%s\n' "$body" | grep -qE '^## [0-9]'; then die "a body line starts with '## <number>', which the thread watcher reads as a new entry; reword it"; fi
    start=$(date +%s)
    if ! wait_idle "$sid" "$MAX_WAIT"; then
      [ "$opt" = --no-compact ] || die "still running after 15 min; nothing compacted or posted, run post again later"
      echo "relay-opencode: still running after 15 min, posting anyway" >&2
    fi
    if [ "$opt" != --no-compact ]; then
      opencode api session.compact --param "sessionID=$sid" -d '{}' >/dev/null || die "compaction request failed; entry not posted"
      sleep 3
      wait_idle "$sid" "$MAX_WAIT" || die "compaction still running after 15 min; entry not posted"
      echo "compacted in $(( $(date +%s) - start ))s"
    fi
    last=$(grep -oE '^## [0-9]+ · ' "$t" | awk '{print $2}' | sort -n | tail -1 || true)
    n=$(( ${last:-0} + 1 ))
    printf '\n## %s · lead · %s\n%s\n' "$n" "$(date '+%Y-%m-%d %H:%M')" "$body" >> "$t"
    "$HERE/nudge-opencode.sh" "$t" "$n" "$sid" | grep -q '"delivery"' || die "entry $n posted but nudge failed; run nudge-opencode.sh $t $n $sid"
    echo "posted entry $n, nudged $sid" ;;
  *) sed -n 2,16p "$0"; exit 2 ;;
esac
