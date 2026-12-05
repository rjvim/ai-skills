#!/usr/bin/env bash
# Import an .excalidraw file into the local ExcaliDash as a new board.
# Usage: import-excalidraw.sh <file.excalidraw> '<board name>'
# Reads the login from $EXCALIDASH_DIR/.credentials (ADMIN_EMAIL, ADMIN_PASSWORD).
# excalidraw.com "stickynote" elements become rounded, filled rectangles,
# because the open-source editor does not know that element type.
set -euo pipefail

file="${1:?usage: import-excalidraw.sh <file> '<name>'}"
name="${2:-$(basename "$file" .excalidraw)}"
dir="${EXCALIDASH_DIR:-$HOME/Projects/RJVIM/excalidash}"
base="${EXCALIDASH_URL:-https://excalidash.test}"

email=$(grep '^ADMIN_EMAIL=' "$dir/.credentials" | cut -d= -f2-)
password=$(grep '^ADMIN_PASSWORD=' "$dir/.credentials" | cut -d= -f2-)

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT  # security-ok: removes only the mktemp folder this script made
jar="$work/cookies"

csrf=$(curl -sk -c "$jar" -b "$jar" "$base/api/csrf-token" |
  python3 -I -c 'import sys,json;print(json.load(sys.stdin)["token"])')

EMAIL="$email" PASSWORD="$password" python3 -I -c \
  'import json,os;print(json.dumps({"email":os.environ["EMAIL"],"password":os.environ["PASSWORD"]}))' \
  > "$work/login.json"
code=$(curl -sk -c "$jar" -b "$jar" -o /dev/null -w '%{http_code}' \
  -X POST "$base/api/auth/login" -H 'Content-Type: application/json' \
  -H "x-csrf-token: $csrf" --data-binary @"$work/login.json")
[ "$code" = 200 ] || { echo "login failed: HTTP $code" >&2; exit 1; }

python3 -I - "$file" "$name" "$work/body.json" <<'PY'
import json, sys
src, name, out = sys.argv[1:4]
d = json.load(open(src))
els = d.get("elements", [])
notes = {e["id"] for e in els if e.get("type") == "stickynote"}
for e in els:
    if e["id"] in notes:
        e["type"] = "rectangle"
        e.pop("baseHeight", None)
        e["fillStyle"] = "solid"
        e["roundness"] = {"type": 3}
    elif e.get("type") == "text" and e.get("containerId") in notes:
        e["verticalAlign"] = "middle"
        e["textAlign"] = "center"
app = d.get("appState", {})
body = {
    "name": name,
    "elements": els,
    "appState": {"viewBackgroundColor": app.get("viewBackgroundColor", "#ffffff"),
                 "gridSize": app.get("gridSize")},
    "files": d.get("files", {}),
}
json.dump(body, open(out, "w"))
print(f"{len(els)} elements, {len(notes)} sticky notes converted", file=sys.stderr)
PY

curl -sk -c "$jar" -b "$jar" -X POST "$base/api/drawings" \
  -H 'Content-Type: application/json' -H "x-csrf-token: $csrf" \
  -H 'x-imported-file: true' --data-binary @"$work/body.json" |
  python3 -I -c "import sys,json;d=json.load(sys.stdin);print('$base/editor/'+d['id'])"
