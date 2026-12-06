#!/bin/sh
# Scan skills with Snyk Agent Scan, the same scanner skills.sh shows as "Snyk".
#
#   scripts/snyk-scan.sh                     every skill under skills/
#   scripts/snyk-scan.sh rjv-session-link    one or more named skills
#
# Needs a Snyk token: run scripts/save-snyk-token.sh once. Free accounts have a daily scan limit.
# Sends the named skills' text to Snyk. The scanner runs with HOME set to an empty
# temporary folder holding only copies of those skills, so no other agent config,
# MCP server or skill on this machine is seen or sent.
set -eu
root=$(git rev-parse --show-toplevel) || exit 2
tokfile="$HOME/.config/snyk/agent-scan-token"
[ -s "$tokfile" ] || { echo "No Snyk token. Run scripts/save-snyk-token.sh first." >&2; exit 2; }
command -v uvx >/dev/null || { echo "uvx is required (brew install uv)." >&2; exit 2; }
uvx=$(command -v uvx)
[ $# -gt 0 ] || set -- $(cd "$root/skills" && ls -d */ | tr -d /)

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM  # security-ok: removes only the mktemp folder made above
mkdir -p "$tmp/.claude/skills"
for s in "$@"; do
  [ -d "$root/skills/$s" ] || { echo "No such skill: $s" >&2; exit 2; }
  cp -R "$root/skills/$s" "$tmp/.claude/skills/"
done

IFS= read -r token < "$tokfile"
real=$HOME
SNYK_TOKEN=$token UV_CACHE_DIR="$real/.cache/uv" UV_TOOL_DIR="$real/.local/share/uv/tools" HOME=$tmp \
  "$uvx" --quiet snyk-agent-scan@latest scan --skills --print-full-descriptions
