#!/bin/sh
# Save your Snyk API token for scripts/snyk-scan.sh. It asks for the token and hides what you paste.
# Get the token at https://app.snyk.io/account (Auth Token).
set -eu
dir="$HOME/.config/snyk"
file="$dir/agent-scan-token"
mkdir -p "$dir"
printf 'Paste your Snyk token, then press Enter: '
stty -echo
trap 'stty echo' EXIT INT TERM
IFS= read -r t
stty echo
echo
[ -n "$t" ] || { echo "No token entered, nothing saved." >&2; exit 1; }
umask 077
printf '%s\n' "$t" > "$file"
chmod 600 "$file"
echo "Saved to $file (only you can read it)."
