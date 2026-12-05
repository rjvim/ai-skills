#!/bin/sh
# Print the skills.sh security audit verdicts (Gen Agent Trust Hub, Socket, Snyk) for skills in this repo.
#
#   scripts/audit-status.sh                     every skill under skills/
#   scripts/audit-status.sh rjv-session-link    one or more named skills
#
# skills.sh audits the pushed version, some time after the push. Exit 1 when any verdict is Fail.
set -u
root=$(git rev-parse --show-toplevel) || exit 2
repo=rjvim/ai-skills
[ $# -gt 0 ] || set -- $(cd "$root/skills" && ls -d */ | tr -d /)
fail=0
for s in "$@"; do
  out=$(curl -fsSL "https://skills.sh/$repo/$s" 2>/dev/null | python3 -c '
import re, sys
t = sys.stdin.read().replace("\\\"", "\"")
v = re.findall(r"\"children\":\"([A-Za-z ]{3,40})\"\}\],\[\"\$\",\"span\",null,\{[^}]*\"children\":\"(Pass|Warn|Fail)\"", t)
print("  ".join(f"{n}: {r}" for n, r in v) or "no audit yet")')
  printf '%-28s %s\n' "$s" "$out"
  case "$out" in *Fail*) fail=1 ;; esac
done
[ "$fail" = 1 ] && echo "Details: https://skills.sh/$repo/<skill>/security/<snyk|socket>"
exit "$fail"
