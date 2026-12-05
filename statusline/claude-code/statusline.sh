#!/bin/bash
# Claude Code status line.
#
#   acme/web · main · clean                                   ctx 34%  Opus (Thinking)
#
#   left: folder and parent / worktree / branch / clean or dirty
#   right: context used, model, dimmed
#
# Left is flush left, right is flush right against $COLUMNS (Claude Code sets
# COLUMNS and LINES before running this script; tput cannot see the terminal
# from here because stdout is captured).
#
# Input is the statusLine JSON payload on stdin. See
# https://code.claude.com/docs/en/statusline for the field list.
#
# Knobs:
#   NO_COLOR / TERM=dumb           disable ANSI
#   CLAUDE_STATUSLINE_MARGIN       columns to hold back from the right edge (default 0)

# Character-accurate width measurement needs a UTF-8 locale: the separator is a
# multibyte middle dot, and ${#s} counts bytes under the C locale.
export LC_ALL="${CLAUDE_STATUSLINE_LOCALE:-en_US.UTF-8}"

input=$(cat)

# --- payload ----------------------------------------------------------------
# One jq call, so a render costs a single subprocess. The separator is US
# (0x1f) rather than a tab: tab counts as IFS whitespace, so bash would collapse
# a run of them and silently shift every field past an empty one.
IFS=$'\x1f' read -r cwd worktree model thinking fast used_pct <<EOF
$(printf '%s' "$input" | jq -j '
  [ (.workspace.current_dir // .cwd // "")
  , (.worktree.name // .workspace.git_worktree // "")
  , (.model.display_name // "")
  , (if .thinking.enabled then "1" else "" end)
  , (if .fast_mode then "1" else "" end)
  , ((.context_window.used_percentage // 0) | tostring)
  ] | join("\u001f")' 2>/dev/null)
EOF

[ -z "$cwd" ] && cwd="$PWD"

# --- colours ----------------------------------------------------------------
if [ -n "$NO_COLOR" ] || [ "$TERM" = "dumb" ]; then
  CYAN= GREEN= YELLOW= DIM= GRAY= RESET=
else
  CYAN=$'\033[36m'
  GREEN=$'\033[32m'
  YELLOW=$'\033[33m'
  DIM=$'\033[2m'
  GRAY=$'\033[90m'
  RESET=$'\033[0m'
fi

# --- left: path -------------------------------------------------------------
# The current folder and its parent, nothing above that. A full path pushes the
# branch and the context meter off a narrow terminal, and the two folders that
# matter are the ones you are in and the one holding it.
#
# Home alone renders as `~/`, and a folder sitting directly in home keeps its
# `~/` so it never looks like a bare relative path.
path="$cwd"
case "$path" in
  "$HOME") path="~/" ;;
  "$HOME"/*)
    rest="${path#$HOME/}"
    case "$rest" in
      */*) path="$(basename "$(dirname "$cwd")")/$(basename "$cwd")" ;;
      *) path="~/$rest" ;;
    esac
    ;;
  /) path="/" ;;
  *)
    parent="$(dirname "$cwd")"
    # A folder directly under root has no parent worth printing, and gluing one
    # on gives `//tmp`.
    if [ "$parent" = "/" ]; then path="/$(basename "$cwd")"
    else path="$(basename "$parent")/$(basename "$cwd")"
    fi
    ;;
esac
[ -n "$worktree" ] && path="${path}@${worktree}"

# --- left: branch and dirty state -------------------------------------------
branch=""
state=""
if git -C "$cwd" --no-optional-locks rev-parse --git-dir >/dev/null 2>&1; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --quiet --short HEAD 2>/dev/null)
  if [ -z "$branch" ]; then
    branch=$(git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
    [ -z "$branch" ] && branch="detached"
  fi
  # head -1 is enough to answer clean-or-dirty, and it SIGPIPEs git early on a
  # large working tree instead of walking the whole status.
  if [ -n "$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null | head -1)" ]; then
    state="dirty"
  else
    state="clean"
  fi
fi

sep="${DIM} · ${RESET}"
left="${CYAN}${path}${RESET}"
left_plain="$path"
if [ -n "$branch" ]; then
  left="${left}${sep}${CYAN}${branch}${RESET}"
  left_plain="${left_plain} · ${branch}"
fi
if [ "$state" = "clean" ]; then
  left="${left}${sep}${GREEN}clean${RESET}"
  left_plain="${left_plain} · clean"
elif [ "$state" = "dirty" ]; then
  left="${left}${sep}${YELLOW}dirty${RESET}"
  left_plain="${left_plain} · dirty"
else
  left="${left}${sep}${DIM}—${RESET}"
  left_plain="${left_plain} · —"
fi

# --- right: context, model --------------------------------------------------
right_plain=""

pct=$(printf '%.0f' "${used_pct:-0}" 2>/dev/null)
[ -n "$pct" ] && right_plain="ctx ${pct}%"

if [ -n "$model" ]; then
  params=""
  [ -n "$thinking" ] && params="Thinking"
  [ -n "$fast" ] && params="${params:+$params, }Fast"
  right_plain="${right_plain:+$right_plain  }$model${params:+ ($params)}"
fi

right="${GRAY}${right_plain}${RESET}"

# --- layout -----------------------------------------------------------------
width=${COLUMNS:-80}
margin=${CLAUDE_STATUSLINE_MARGIN:-0}
width=$((width - margin))
[ "$width" -lt 20 ] && width=20

lw=${#left_plain}
rw=${#right_plain}
gap=$((width - lw - rw))

if [ "$gap" -lt 2 ]; then
  # Not enough room: keep the right block whole and trim the head of the path,
  # since the tail (repo, branch, state) is the part worth reading.
  budget=$((width - rw - 2))
  if [ "$budget" -lt 8 ]; then
    printf '%s' "$right"
    exit 0
  fi
  trimmed="…${left_plain: -$((budget - 1))}"
  printf '%s%*s%s' "${CYAN}${trimmed}${RESET}" "$((width - ${#trimmed} - rw))" "" "$right"
  exit 0
fi

printf '%s%*s%s' "$left" "$gap" "" "$right"
