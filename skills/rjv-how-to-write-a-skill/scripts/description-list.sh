#!/usr/bin/env bash
# description-list.sh <skills-dir> [git-ref]
# Print one "name: description" line per skill under <skills-dir>, as the
# agent's skill list would show them. With a git ref, list the skills as they
# were at that ref, renamed and deleted ones too (for an old-vs-new routing check).
set -eu
case "${1:-}" in
  -h|--help) sed -n '2,5s/^# //p' "$0"; exit 0 ;;
  "") echo "Give the skills folder. See --help." >&2; exit 2 ;;
esac
dir=$1 ref=${2:-}
[ -n "$ref" ] || [ -d "$dir" ] || { echo "No such folder: $dir" >&2; exit 1; }
line() {
  desc=$(awk '/^description:/{sub(/^description:[ ]*/,""); gsub(/^"|"$/,""); print; exit}')
  printf -- '- %s: %s\n' "$1" "$desc"
}
n=0
if [ -n "$ref" ]; then
  names=$(git -C "$dir" ls-tree -r --name-only "$ref" -- .)
  while IFS= read -r f; do
    case "$f" in */*/*) ;; */SKILL.md) git -C "$dir" show "$ref:./$f" | line "${f%/SKILL.md}"; n=1 ;; esac
  done <<< "$names"
else
  for f in "$dir"/*/SKILL.md; do
    [ -f "$f" ] || continue
    line "$(basename "$(dirname "$f")")" < "$f"; n=1
  done
fi
[ "$n" = 1 ] || { echo "No skills found in $dir" >&2; exit 1; }
