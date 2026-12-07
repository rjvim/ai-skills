#!/bin/bash
# Usage: watch-context.sh [ollama-log] [limit]
# Pure watcher for a Claude Code Monitor or a background command. Tails the Ollama server log
# and parses `prefix_cache ... "cache hit|miss" total=<tokens>`, the prompt size of each request.
# Prints `CONTEXT: request at N tokens (> LIMIT)` once when N > limit; re-arms when N < limit/2.
# Default log: ~/.ollama/logs/server.log, else ~/Library/Logs/ollama-daemon.log. Default limit: 100000.
set -eu
LOG="${1:-}"; LIMIT="${2:-100000}"
if [ -z "$LOG" ]; then
  for c in "$HOME/.ollama/logs/server.log" "$HOME/Library/Logs/ollama-daemon.log"; do
    [ -f "$c" ] && { LOG="$c"; break; }
  done
fi
[ -n "$LOG" ] && [ -f "$LOG" ] || { echo "watch-context: no Ollama log found; pass its path" >&2; exit 2; }
case "$LIMIT" in ''|*[!0-9]*) echo "watch-context: limit must be a number" >&2; exit 2 ;; esac
# TAIL_FROM_START=1 reads the file from the top (used by tests); default is new lines only.
if [ "${TAIL_FROM_START:-0}" = 1 ]; then N=+1; else N=0; fi
tail -n "$N" -F "$LOG" 2>/dev/null | awk -v lim="$LIMIT" '
  /prefix_cache.*cache (hit|miss)/ && match($0, /total=[0-9]+/) {
    n = substr($0, RSTART + 6, RLENGTH - 6) + 0
    if (n > lim && !warned) { print "CONTEXT: request at " n " tokens (> " lim ")"; fflush(); warned = 1 }
    if (n < lim / 2) warned = 0
  }'
