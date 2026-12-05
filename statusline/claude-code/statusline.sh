#!/bin/bash
# Claude Code status line.
#
#   acme/web · main · clean        ctx ███░░░░░░░ 34%  5h 12%  week 4%  Opus (Thinking)
#
#   left: folder and parent / worktree / branch / clean or dirty
#   right: context bar coloured by how full it is, the plan's usage windows,
#          then the model
#
# See statusline/SPEC.md for the row-by-row contract this draws, and this
# folder's README for the parts of it Claude Code cannot supply.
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
#   CLAUDE_STATUSLINE_MARGIN       columns to hold back from the right edge (default 6).
#                                  COLUMNS is the full terminal width, but Claude Code
#                                  draws the line inside padding, so a line that fills
#                                  COLUMNS gets its end cut off with an ellipsis.

# Character-accurate width measurement needs a UTF-8 locale: the separator is a
# multibyte middle dot, and ${#s} counts bytes under the C locale.
export LC_ALL="${CLAUDE_STATUSLINE_LOCALE:-en_US.UTF-8}"

input=$(cat)

# --- payload ----------------------------------------------------------------
# One jq call, so a render costs a single subprocess. The separator is US
# (0x1f) rather than a tab: tab counts as IFS whitespace, so bash would collapse
# a run of them and silently shift every field past an empty one.
# `// ""` rather than `// 0`: the spec says a number the CLI does not send
# leaves its whole segment out, and context_window.used_percentage is null early
# in a session, so `// 0` would print a confident `ctx 0%` instead.
# It must be `""` and not `empty`: inside this array `empty` yields no element at
# all, so one absent window would shift every later field a slot to the left. A
# real 0 survives `// ""`, because jq falls through only on null and false.
IFS=$'\x1f' read -r cwd worktree model thinking fast used_pct five_pct week_pct spend_pct spend_period <<EOF
$(printf '%s' "$input" | jq -j '
  [ (.workspace.current_dir // .cwd // "")
  , (.worktree.name // .workspace.git_worktree // "")
  , (.model.display_name // "")
  , (if .thinking.enabled then "1" else "" end)
  , (if .fast_mode then "1" else "" end)
  , ((.context_window.used_percentage // "") | tostring)
  , ((.rate_limits.five_hour.used_percentage // "") | tostring)
  , ((.rate_limits.seven_day.used_percentage // "") | tostring)
  , ((.rate_limits.spend_limit.used_percentage // "") | tostring)
  , (.rate_limits.spend_limit.period // "")
  ] | join("\u001f")' 2>/dev/null)
EOF

[ -z "$cwd" ] && cwd="$PWD"

# --- colours ----------------------------------------------------------------
if [ -n "$NO_COLOR" ] || [ "$TERM" = "dumb" ]; then
  CYAN= GREEN= YELLOW= ORANGE= RED= MAGENTA= DIM= GRAY= RESET=
  GREEN_BG= YELLOW_BG= ORANGE_BG= RED_BG= TRACK_BG=
else
  CYAN=$'\033[36m'
  GREEN=$'\033[32m'
  YELLOW=$'\033[33m'
  ORANGE=$'\033[38;5;208m'
  RED=$'\033[31m'
  MAGENTA=$'\033[35m'
  GREEN_BG=$'\033[42m'
  YELLOW_BG=$'\033[43m'
  ORANGE_BG=$'\033[48;5;208m'
  RED_BG=$'\033[41m'
  TRACK_BG=$'\033[48;5;238m'
  DIM=$'\033[2m'
  GRAY=$'\033[90m'
  RESET=$'\033[0m'
fi

# Colour for a percentage: green under 50, yellow to 65, orange to 80, red.
level_colour() {
  if   [ "$1" -ge 80 ]; then printf '%s' "$RED"
  elif [ "$1" -ge 65 ]; then printf '%s' "$ORANGE"
  elif [ "$1" -ge 50 ]; then printf '%s' "$YELLOW"
  else printf '%s' "$GREEN"
  fi
}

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
# The spec allows two git calls per redraw. `status --porcelain -b` answers all
# three questions at once — is this a repo, which branch, any changes — because
# it prints the branch as a `## ` header before the first changed file. head -2
# is all we need from it, and it SIGPIPEs git early on a large working tree
# instead of letting it walk the whole status. Outside a repo it writes nothing
# to stdout, which is how "not a repo" is detected without a separate call.
branch=""
state=""
head_line=""
first_change=""
{ IFS= read -r head_line; IFS= read -r first_change; } <<EOF
$(git -C "$cwd" --no-optional-locks status --porcelain -b 2>/dev/null | head -2)
EOF

case "$head_line" in
  "## "*)
    ref="${head_line#'## '}"
    # A fresh repo reports `## No commits yet on main`.
    ref="${ref#No commits yet on }"
    if [ "$ref" = "HEAD (no branch)" ]; then
      # The one case needing a second call: a detached head shows the short hash.
      branch=$(git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
      [ -z "$branch" ] && branch="detached"
    else
      # `## main...origin/main [ahead 1]` — the tracking half is not ours to show.
      branch="${ref%%...*}"
    fi
    if [ -n "$first_change" ]; then state="dirty"; else state="clean"; fi
    ;;
esac

sep="${DIM} · ${RESET}"
left="${CYAN}${path}${RESET}"
left_plain="$path"
if [ -n "$branch" ]; then
  left="${left}${sep}${CYAN}${branch}${RESET}"
  left_plain="${left_plain} · ${branch}"
fi
# Outside a git repo the left part is the folder alone. A `—` placeholder here
# would be the same lie as printing `0%` for a number the CLI never sent.
if [ "$state" = "clean" ]; then
  left="${left}${sep}${GREEN}clean${RESET}"
  left_plain="${left_plain} · clean"
elif [ "$state" = "dirty" ]; then
  left="${left}${sep}${YELLOW}dirty${RESET}"
  left_plain="${left_plain} · dirty"
fi

# --- right: context bar, model ---------------------------------------------
# The context bar fills and changes colour as the window fills: green under
# 50%, yellow to 65%, orange to 80%, red above. Models get worse as context
# grows, so the colour is the warning to compact or start fresh.
# Absent, not zero: until the first API response Claude Code sends no
# used_percentage at all, and the whole segment stays off rather than claiming
# an empty context.
ctx_plain=""; ctx=""
if [ -n "$used_pct" ]; then
  pct=$(printf '%.0f' "$used_pct" 2>/dev/null) || pct=""
fi
if [ -n "${pct:-}" ]; then
  [ "$pct" -gt 100 ] && pct=100
  [ "$pct" -lt 0 ] && pct=0

  if   [ "$pct" -ge 80 ]; then BAR=$RED;    BAR_BG=$RED_BG
  elif [ "$pct" -ge 65 ]; then BAR=$ORANGE; BAR_BG=$ORANGE_BG
  elif [ "$pct" -ge 50 ]; then BAR=$YELLOW; BAR_BG=$YELLOW_BG
  else                         BAR=$GREEN;  BAR_BG=$GREEN_BG
  fi

  # The bar is drawn with coloured spaces. Glyphs such as ▰ or █ are
  # "ambiguous width" in Unicode: the terminal draws them one column wide,
  # but Claude Code may count them as two, think the line is too long and
  # cut the model name off the end. A space is always one column.
  cells=10
  filled=$(( (pct * cells + 50) / 100 ))
  [ "$pct" -gt 0 ] && [ "$filled" -eq 0 ] && filled=1
  on=""; off=""
  i=0; while [ $i -lt $filled ]; do on="${on} "; i=$((i + 1)); done
  while [ $i -lt $cells ]; do off="${off} "; i=$((i + 1)); done

  ctx_plain="ctx ${on}${off} ${pct}%"
  if [ -n "$RESET" ]; then
    ctx="${GRAY}ctx${RESET} ${BAR_BG}${on}${TRACK_BG}${off}${RESET} ${BAR}${pct}%${RESET}"
  else
    ctx="ctx $(printf '%s' "$on" | tr ' ' '#')$(printf '%s' "$off" | tr ' ' '-') ${pct}%"
  fi
fi

model_plain=""
if [ -n "$model" ]; then
  params=""
  [ -n "$thinking" ] && params="Thinking"
  [ -n "$fast" ] && params="${params:+$params, }Fast"
  model_plain="$model${params:+ ($params)}"
fi

# Plan usage. Claude Code sends rate_limits only for subscription plans or
# behind a Claude apps gateway, drops each window once its resets_at passes,
# and may send one window and not another — so each part shows only when its
# own number arrives.
#
# spend_limit is the gateway's window, and its period names the label the spec
# asks for: `day`, `week` or `month`. The period arrives in a separate request
# from the percentage, so until it does the window is labelled `spend`.
case "$spend_period" in
  daily)   spend_label="day" ;;
  weekly)  spend_label="week" ;;
  monthly) spend_label="month" ;;
  *)       spend_label="spend" ;;
esac

usage_plain=""; usage=""
for pair in "5h:$five_pct" "week:$week_pct" "$spend_label:$spend_pct"; do
  label=${pair%%:*}; val=${pair#*:}
  [ -z "$val" ] && continue
  val=$(printf '%.0f' "$val" 2>/dev/null) || continue
  usage_plain="${usage_plain:+$usage_plain  }$label $val%"
  usage="${usage:+$usage  }${GRAY}$label${RESET} $(level_colour "$val")$val%${RESET}"
done

right_plain="$ctx_plain"
right="$ctx"
right_plain="${right_plain}${usage_plain:+${right_plain:+  }$usage_plain}"
right="${right}${usage:+${right:+  }$usage}"
right_plain="${right_plain}${model_plain:+${right_plain:+  }$model_plain}"
right="${right}${model_plain:+${right:+  }${MAGENTA}${model_plain}${RESET}}"

# --- layout -----------------------------------------------------------------
width=${COLUMNS:-80}
margin=${CLAUDE_STATUSLINE_MARGIN:-6}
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
