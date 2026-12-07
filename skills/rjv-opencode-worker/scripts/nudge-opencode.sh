#!/bin/bash
# Usage: nudge-opencode.sh [--dry-run] [--again] <thread-file> <entry-number> [session-id]
#   --again: fresh message id, to re-nudge a stalled worker for the same entry (the same id is deduplicated).
#        nudge-opencode.sh --find <thread-file>      print the worker's session id and exit (relay-opencode.sh uses this)
# Wakes an opencode worker after a lead entry: opencode does not re-invoke the model when a background
# watcher prints, so the lead sends a short prompt through the opencode server API instead.
# No session id: uses the latest `session: ses_...` line in the thread, else finds the one session whose title contains the thread's folder name;
# fails when zero or several match, so a prompt never lands in another thread's session. --dry-run prints the session id and the JSON, sends nothing.
set -eu
DRY=0; FIND=0; AGAIN=0
while :; do
  case "${1:-}" in
    --dry-run) DRY=1; shift ;;
    --find) FIND=1; shift ;;
    --again) AGAIN=1; shift ;;
    *) break ;;
  esac
done
F="${1:-}"; N="${2:-}"; SID="${3:-}"
if [ "$FIND" = 1 ]; then N=find; fi
[ -n "$F" ] && [ -n "$N" ] || { echo "usage: nudge-opencode.sh [--dry-run] [--again] <thread-file> <entry-number> [session-id]" >&2; exit 2; }
[ -f "$F" ] || { echo "no such thread file: $F" >&2; exit 2; }
F="$(cd "$(dirname "$F")" && pwd)/$(basename "$F")"   # absolute, so the message id is the same however the path was typed
if [ -z "$SID" ]; then
  SID=$(grep -oE '^session: ses_[A-Za-z0-9]+' "$F" | tail -1 | cut -d' ' -f2 || true)
fi
if [ -z "$SID" ]; then
  FOLDER=$(basename "$(dirname "$F")")
  SID=$(opencode api session.list | python3 -c '
import sys, json
folder = sys.argv[1].lower()
hits = [s for s in json.load(sys.stdin)["data"] if folder in s.get("title", "").lower()]
if len(hits) != 1:
    sys.stderr.write("%d sessions match folder %r; pass the session id:\n" % (len(hits), folder))
    for s in hits:
        sys.stderr.write("  %s  %s\n" % (s["id"], s.get("title", "")))
    sys.exit(1)
print(hits[0]["id"])
' "$FOLDER")
fi
if [ "$FIND" = 1 ]; then echo "$SID"; exit 0; fi
# The message id must match ^msg_ (openapi Session.Message.ID); same thread+entry+session resends dedupe.
SALT=""; [ "$AGAIN" = 1 ] && SALT="|$(date +%s)"
MID="msg_nudge$(printf '%s|%s|%s%s' "$F" "$N" "$SID" "$SALT" | shasum | cut -c1-20)"
BODY=$(python3 -c '
import sys, json
print(json.dumps({"id": sys.argv[3], "text": "New lead entry %s in %s: read it (tail the file) and continue. If you were just compacted, first re-read the brief named in the thread and the last 3 entries." % (sys.argv[1], sys.argv[2])}))
' "$N" "$F" "$MID")
if [ "$DRY" = 1 ]; then
  echo "session: $SID"
  echo "body: $BODY"
  exit 0
fi
opencode api session.prompt --param "sessionID=$SID" -d "$BODY"
