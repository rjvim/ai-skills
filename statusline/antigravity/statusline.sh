#!/bin/bash
# Antigravity (agy) status line — matches ../SPEC.md.
#
#   RJVIM/ai-skills · main · clean              ctx ██░░░░░░░░ 18%  5h 8%  week 20%  Gemini 3 Pro (Thinking)
#
#   left:  folder/parent[@worktree] · branch · clean|dirty
#   right: ctx bar + %, quota windows used (5h / day / week / month), model
#
# Input is the statusLine JSON payload on stdin. See
# https://antigravity.google/docs/cli/statusline for the field list.
#
# Knobs:
#   NO_COLOR / TERM=dumb           disable ANSI colours (# and - for bar cells)
#   AGY_STATUSLINE_MARGIN          columns held back from the right edge (default 6)
#   AGY_STATUSLINE_LOCALE          UTF-8 locale used to measure width (default en_US.UTF-8)

export LC_ALL="${AGY_STATUSLINE_LOCALE:-en_US.UTF-8}"

input=$(cat)

# --- payload (single jq process) --------------------------------------------
IFS=$'\x1f' read -r cwd worktree model thinking fast ctx_pct ctx_gt0 five_pct day_pct week_pct month_pct term_width <<EOF
$(printf '%s' "$input" | jq -j '
  . as $in
  | def bucket_used($k):
      ($in.quota[$k]) as $b
      | if ($b == null) or ($b.disabled == true) or ($b.remaining_fraction == null) then null
        else (((1 - $b.remaining_fraction) * 100) | round | if . < 0 then 0 elif . > 100 then 100 else . end) end;
    def first_used($keys):
      reduce $keys[] as $k (null; if . != null then . else bucket_used($k) end);
  ((.model.id // .model.display_name // "") | ascii_downcase) as $m
  | (if ($m | contains("gemini")) then "gemini"
     elif $m != "" then "3p"
     elif (.quota["gemini-5h"] // .quota["gemini-daily"] // .quota["gemini-day"] // .quota["gemini-weekly"] // .quota["gemini-week"] // .quota["gemini-monthly"] // .quota["gemini-month"]) then "gemini"
     else "3p" end) as $q
  | (.context_window.used_percentage) as $u
  | (if (.context_window == null) or ($u == null) then null
     elif ($u == 0 and (.context_window | has("current_usage")) and .context_window.current_usage == null and (.context_window.context_window_size // 0) == 0) then null
     else ($u | round | if . < 0 then 0 elif . > 100 then 100 else . end) end) as $c
  | [ (.workspace.current_dir // .cwd // "")
    , (.worktree.name // .workspace.git_worktree // "")
    , (.model.display_name // "")
    , (if (((.model.effort // "") != "" and (.model.effort // "") != "none" and (.model.effort // "") != "off") or (.thinking.enabled == true)) then "1" else "" end)
    , (if .fast_mode == true then "1" else "" end)
    , (if $c == null then "" else ($c | tostring) end)
    , (if ($u != null and $u > 0) then "1" else "" end)
    , ((first_used(["\($q)-5h"]) // "") | tostring)
    , ((first_used(["\($q)-daily", "\($q)-day"]) // "") | tostring)
    , ((first_used(["\($q)-weekly", "\($q)-week"]) // "") | tostring)
    , ((first_used(["\($q)-monthly", "\($q)-month"]) // "") | tostring)
    , ((.terminal_width // "") | tostring)
    ] | join("\u001f")' 2>/dev/null)
EOF

[ -z "$cwd" ] && cwd="$PWD"
# Strip any trailing slash (except root `/`).
while [ "${#cwd}" -gt 1 ] && [ "${cwd%/}" != "$cwd" ]; do cwd="${cwd%/}"; done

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

level_colour() {
  if   [ "$1" -ge 80 ]; then printf '%s' "$RED"
  elif [ "$1" -ge 65 ]; then printf '%s' "$ORANGE"
  elif [ "$1" -ge 50 ]; then printf '%s' "$YELLOW"
  else printf '%s' "$GREEN"
  fi
}

# --- left: git (at most two git calls per redraw) ---------------------------
branch=""
state=""
display_dir="$cwd"
git_info=$(git -C "$cwd" --no-optional-locks rev-parse --path-format=absolute --is-inside-work-tree --show-toplevel --git-dir --git-common-dir 2>/dev/null)
if [ $? -eq 0 ]; then
  {
    read -r in_wt
    read -r toplevel
    read -r git_dir
    read -r git_common_dir
  } <<EOF
$git_info
EOF
  if [ "$in_wt" = "true" ]; then
    if [ -n "$git_dir" ] && [ -n "$git_common_dir" ] && [ "$git_dir" != "$git_common_dir" ]; then
      [ -z "$worktree" ] && worktree="${git_dir##*/}"
      if [ "$cwd" = "$toplevel" ] && [ "${git_common_dir##*/}" = ".git" ]; then
        display_dir="${git_common_dir%/.git}"
      fi
    fi
    porcelain=$(git -C "$cwd" --no-optional-locks status --porcelain=v2 --branch 2>/dev/null)
    oid=""
    head_name=""
    dirty=""
    while IFS= read -r line; do
      case "$line" in
        "# branch.oid "*) oid="${line#\# branch.oid }" ;;
        "# branch.head "*) head_name="${line#\# branch.head }" ;;
        "#"*|"") ;;
        *) dirty=1; break ;;
      esac
    done <<EOF
$porcelain
EOF
    if [ "$head_name" = "(detached)" ]; then
      if [ -n "$oid" ] && [ "$oid" != "(initial)" ]; then
        branch="${oid:0:7}"
      else
        branch="detached"
      fi
    elif [ -n "$head_name" ]; then
      branch="$head_name"
    fi
    if [ -n "$dirty" ]; then
      state="dirty"
    else
      state="clean"
    fi
  fi
fi

# --- left: path (L1) + branch (L2) + state (L3) -----------------------------
path="$display_dir"
case "$path" in
  "$HOME") path="~/" ;;
  "$HOME"/*)
    rest="${path#$HOME/}"
    case "$rest" in
      */*)
        parent="${display_dir%/*}"
        path="${parent##*/}/${display_dir##*/}"
        ;;
      *) path="~/$rest" ;;
    esac
    ;;
  /) path="/" ;;
  *)
    parent="${display_dir%/*}"
    if [ -z "$parent" ] || [ "$parent" = "$display_dir" ]; then
      path="/${display_dir#/}"
    else
      path="${parent##*/}/${display_dir##*/}"
    fi
    ;;
esac
[ -n "$worktree" ] && path="${path}@${worktree}"

sep="${DIM} · ${RESET}"
suffix=""
suffix_plain=""
if [ -n "$branch" ]; then
  suffix="${suffix}${sep}${CYAN}${branch}${RESET}"
  suffix_plain="${suffix_plain} · ${branch}"
fi
if [ "$state" = "clean" ]; then
  suffix="${suffix}${sep}${GREEN}clean${RESET}"
  suffix_plain="${suffix_plain} · clean"
elif [ "$state" = "dirty" ]; then
  suffix="${suffix}${sep}${YELLOW}dirty${RESET}"
  suffix_plain="${suffix_plain} · dirty"
fi
left="${CYAN}${path}${RESET}${suffix}"
left_plain="${path}${suffix_plain}"

# --- right: R1 context, R2/R3 limits, R4 model ------------------------------
right=""
right_plain=""

if [ -n "$ctx_pct" ]; then
  pct="$ctx_pct"
  if   [ "$pct" -ge 80 ]; then BAR=$RED;    BAR_BG=$RED_BG
  elif [ "$pct" -ge 65 ]; then BAR=$ORANGE; BAR_BG=$ORANGE_BG
  elif [ "$pct" -ge 50 ]; then BAR=$YELLOW; BAR_BG=$YELLOW_BG
  else                         BAR=$GREEN;  BAR_BG=$GREEN_BG
  fi
  cells=10
  filled=$(( (pct * cells + 50) / 100 ))
  [ -n "$ctx_gt0" ] && [ "$filled" -eq 0 ] && filled=1
  if [ -n "$RESET" ]; then
    on=""; off=""
    i=0; while [ $i -lt $filled ]; do on="${on} "; i=$((i + 1)); done
    while [ $i -lt $cells ]; do off="${off} "; i=$((i + 1)); done
    ctx_seg="${GRAY}ctx${RESET} ${BAR_BG}${on}${TRACK_BG}${off}${RESET} ${BAR}${pct}%${RESET}"
    ctx_seg_plain="ctx ${on}${off} ${pct}%"
  else
    on=""; off=""
    i=0; while [ $i -lt $filled ]; do on="${on}#"; i=$((i + 1)); done
    while [ $i -lt $cells ]; do off="${off}-"; i=$((i + 1)); done
    ctx_seg="ctx ${on}${off} ${pct}%"
    ctx_seg_plain="$ctx_seg"
  fi
  right="$ctx_seg"
  right_plain="$ctx_seg_plain"
fi

for pair in "5h:$five_pct" "day:$day_pct" "week:$week_pct" "month:$month_pct"; do
  label=${pair%%:*}; val=${pair#*:}
  [ -z "$val" ] && continue
  seg_plain="${label} ${val}%"
  seg="${GRAY}${label}${RESET} $(level_colour "$val")${val}%${RESET}"
  right_plain="${right_plain:+${right_plain}  }${seg_plain}"
  right="${right:+${right}  }${seg}"
done

if [ -n "$model" ]; then
  params=""
  case "$model" in
    *"(Thinking)"*|*"(thinking)"*|*"(Thinking,"*) ;;
    *) [ -n "$thinking" ] && params="Thinking" ;;
  esac
  case "$model" in
    *"(Fast)"*|*"(fast)"*|*", Fast)"*) ;;
    *) [ -n "$fast" ] && params="${params:+${params}, }Fast" ;;
  esac
  model_plain="${model}${params:+ (${params})}"
  right_plain="${right_plain:+${right_plain}  }${model_plain}"
  right="${right:+${right}  }${MAGENTA}${model_plain}${RESET}"
fi

# --- layout -----------------------------------------------------------------
width=${COLUMNS:-${term_width:-80}}
margin=${AGY_STATUSLINE_MARGIN:-6}
width=$((width - margin))
[ "$width" -lt 20 ] && width=20

if [ -z "$right_plain" ]; then
  if [ "${#left_plain}" -gt "$width" ]; then
    l1_budget=$((width - ${#suffix_plain}))
    if [ "$l1_budget" -ge 2 ]; then
      cut_l1="…${path: -$((l1_budget - 1))}"
      printf '%s%s' "${CYAN}${cut_l1}${RESET}" "$suffix"
      exit 0
    fi
  fi
  printf '%s' "$left"
  exit 0
fi

lw=${#left_plain}
rw=${#right_plain}
gap=$((width - lw - rw))

if [ "$gap" -lt 2 ]; then
  # Keep the right part whole and cut the start of L1 with `…` (SPEC.md §Width).
  l1_budget=$((width - ${#suffix_plain} - rw - 2))
  if [ "$l1_budget" -ge 2 ]; then
    cut_l1="…${path: -$((l1_budget - 1))}"
    cut_left="${CYAN}${cut_l1}${RESET}${suffix}"
    cut_lw=$(( ${#cut_l1} + ${#suffix_plain} ))
    printf '%s%*s%s' "$cut_left" "$((width - cut_lw - rw))" "" "$right"
    exit 0
  fi
  budget=$((width - rw - 2))
  if [ "$budget" -lt 4 ]; then
    printf '%s' "$right"
    exit 0
  fi
  trimmed="…${left_plain: -$((budget - 1))}"
  printf '%s%*s%s' "${CYAN}${trimmed}${RESET}" "$((width - ${#trimmed} - rw))" "" "$right"
  exit 0
fi

printf '%s%*s%s' "$left" "$gap" "" "$right"
