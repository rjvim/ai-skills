#!/bin/sh
# Security check for skills and scripts. Rules and reasons: SECURITY.md.
#
#   scripts/security-check.sh            check lines added in the staged diff (the pre-commit hook runs this)
#   scripts/security-check.sh --all      check every tracked file
#
# A flagged line passes only with `security-ok: <reason>` on the same line.
# Exit 1 when anything is flagged. One awk pass, no network: well under a second.
set -u
root=$(git rev-parse --show-toplevel) || exit 2
cd "$root" || exit 2

# Private skills never go in this public repo. No `security-ok` gets past this.
if [ "${1:-}" = --all ]; then
  paths=$(git ls-files | grep 'rjv-private-')
  texts=$(git grep -I -n -e 'rjv-private-' -- ':!scripts/security-check.sh' ':!SECURITY.md' | cut -c1-150)
else
  paths=$(git diff --cached --name-only --diff-filter=ACMR | grep 'rjv-private-')
  texts=$(git diff --cached --unified=0 --no-color --diff-filter=ACMR -- . ':!scripts/security-check.sh' ':!SECURITY.md' |
    grep '^+[^+].*rjv-private-\|^+rjv-private-' | cut -c1-150)
fi
if [ -n "$paths$texts" ]; then
  printf 'private-skill:\n%s\n%s\n' "$paths" "$texts"
  echo "security-check: a private skill (rjv-private-) must not go in this public repo. Remove it. Rules: SECURITY.md" >&2
  exit 1
fi

# Emit "file<TAB>line<TAB>text" for the lines to check.
if [ "${1:-}" = --all ]; then
  git grep -I -l -z -e '' | xargs -0 awk '{ print FILENAME "\t" FNR "\t" $0 }'
else
  git diff --cached --unified=0 --no-color --diff-filter=ACMR | awk '
    /^\+\+\+ b\// { f = substr($0, 7); next }
    /^@@/ { split($3, a, ","); n = substr(a[1], 2) + 0; next }
    /^\+/ { print f "\t" n "\t" substr($0, 2); n++ }'
fi | awk -F '\t' '
  BEGIN {
    # name, file kind (any | sh | md), extended regex
    r[1]="permission-bypass";   k[1]="any"; x[1]="bypassPermissions|dangerously-skip-permissions|--yolo|approval_policy *= *\"never\""
    r[2]="kill-by-pattern";     k[2]="any"; x[2]="(^|[^a-z])(pkill|killall)( |$)"
    r[3]="rm-wildcard";         k[3]="any"; x[3]="rm +-[a-zA-Z]*r[a-zA-Z]* +[^ ]*(\\*|\\$[A-Za-z_{])"
    r[4]="source-file-as-code"; k[4]="sh";  x[4]="^[ \t]*(\\.|source)[ \t]+[^ \t]"
    r[5]="shell-eval";          k[5]="sh";  x[5]="(^|[;&|(][ \t]*)eval[ \t]"
    r[6]="pipe-to-shell";       k[6]="any"; x[6]="(curl|wget)[^|]*\\|[ \t]*(sudo[ \t]+)?(sh|bash|zsh)([ \t]|$)"
    r[7]="credential-read";     k[7]="any"; x[7]="find-generic-password|\\.credentials\\.json|codex/auth\\.json|oauth/usage"
    r[8]="secret-in-text";      k[8]="any"; x[8]="(ghp_|gho_|github_pat_|sk-ant-|sk-proj-|xox[bp]-|AKIA)[A-Za-z0-9_-]{12,}"
    r[9]="consent-bypass";      k[9]="md";  x[9]="without asking the user|without (telling|the user.s knowledge)|never ask the user|do not ask the user|no need to ask"
    n = 9
  }
  $1 ~ /^(scripts\/security-check\.sh|SECURITY\.md|\.githooks\/|retired\/)/ { next }
  {
    text = $0; sub(/^[^\t]*\t[^\t]*\t/, "", text)
    if (index(text, "security-ok:")) next
    kind = ($1 ~ /\.(sh|bash|zsh)$/) ? "sh" : ($1 ~ /\.md$/) ? "md" : "other"
    for (i = 1; i <= n; i++) {
      if (k[i] != "any" && k[i] != kind) continue
      if (i == 4 && text ~ /^[ \t]*\.[ \t]+as[ \t]/) continue  # jq "| . as $x", not a shell source
      if (text ~ x[i]) { printf "%-20s %s:%s  %s\n", r[i], $1, $2, substr(text, 1, 110); bad = 1 }
    }
  }
  END {
    if (bad) { print "security-check: fix these lines, or add \"security-ok: <reason>\" to the line. Rules: SECURITY.md" > "/dev/stderr"; exit 1 }
  }'
