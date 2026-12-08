#!/bin/sh
# Dispatch a Claude worker on any account in the background, watch it, revive it, and carry its questions to the user.
#
#   dispatch.sh start  <dir> <name> <config-dir> <cwd> <brief-file> [model]
#   dispatch.sh watch  <dir>                 # under Monitor; one line per event
#   dispatch.sh status <dir>
#   dispatch.sh say    <dir> <name> <text>   # an answer or a new instruction, delivered as the worker's next message
#   dispatch.sh end    <dir> <name>          # stop it and take it off the watch list
#
# <dir> holds one folder per worker: <dir>/<name>/{session.env,report.md}. The worker appends lines to report.md:
#   PROGRESS: ...   QUESTION: ...   DONE: ...
# A QUESTION ends its turn; the answer comes back as its next message (say). Nothing polls inside the worker.
# watch prints:
#   QUESTION <name>: <text>   take it to the user, then `say` the answer
#   DONE <name>: <text>       review the work
#   BLOCKED <name>            it waits on a permission prompt: the user attaches (command printed)
#   DIED <name> / RESUMED     process gone; resumed by full session id with no flags (same conversation, same
#                             options), at most 3 times an hour, then GAVE-UP
#   STALLED <name>            idle 5 min with no QUESTION or DONE since its last message: nudged once to carry on
#
# Permission mode: a worker follows its account's own setting (permissions.defaultMode in <config-dir>/settings.json).
# On an account the user set to skip prompts, the worker does not ask. This script never turns that on itself.
# DISPATCH_PERMISSION_MODE may be account, default, acceptEdits or plan; the last three override the account for one start.
set -u
cmd=${1:-}; [ $# -gt 0 ] && shift
mode=${DISPATCH_PERMISSION_MODE:-account}
case "$mode" in account|default|acceptEdits|plan) ;; *) echo "bad DISPATCH_PERMISSION_MODE: $mode (use account, default, acceptEdits or plan)"; exit 2 ;; esac
load() { # read cfg, cwd and sid from a session.env as plain data, never run it as shell code
  cfg='' cwd='' sid=''
  while IFS='=' read -r k v; do
    case "$k" in cfg) cfg=$v ;; cwd) cwd=$v ;; sid) sid=$v ;; esac
  done < "$1"
}
agents() { CLAUDE_CONFIG_DIR=$1 claude agents --json --all 2>/dev/null; }
row() { # cfg sid -> "pid status"
  agents "$1" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{const a=JSON.parse(s).find(x=>x.sessionId===process.argv[1]);console.log(a?`${a.pid||0} ${a.state==="blocked"?"blocked":a.status||"gone"}`:"0 gone")}catch{console.log("? ?")}})' "$2"
}
deliver() { # dir name text: the worker gets <text> as its next message, conversation intact
  w=$1/$2; load "$w/session.env"
  CLAUDE_CONFIG_DIR=$cfg claude stop "${sid%%-*}" >/dev/null 2>&1
  (cd "$cwd" && CLAUDE_CONFIG_DIR=$cfg claude --bg --resume "$sid" "$3" >/dev/null 2>&1) || return 1
  date +%s > "$w/.sent"; wc -l < "$w/report.md" | tr -d ' ' > "$w/.mark"; rm -f "$w/.stalled"
}

case "$cmd" in
start)
  dir=$1 name=$2 cfg=$3 cwd=$4 brief=$5 model=${6:-}
  w=$dir/$name
  # One worker per name: a second start while the first lives would run two sessions on one brief.
  if [ -f "$w/session.env" ]; then
    load "$w/session.env"; r=$(row "$cfg" "$sid"); pid=${r%% *}
    if [ "$pid" != 0 ] && [ "$pid" != '?' ] && kill -0 "$pid" 2>/dev/null; then
      echo "refused: $name is already running ($sid); use say to give it more work, or end it first"; exit 1
    fi
  fi
  mkdir -p "$w"; : >> "$w/report.md"
  prompt="You are a worker dispatched by the lead session. Your brief: $brief (read it in full first). Report by appending one line at a time to $w/report.md: 'PROGRESS: <what>' at each milestone, 'QUESTION: <one question for the user, answerable as it stands>' when you need a decision, then end your turn (the answer arrives as your next message), and 'DONE: <branch head, result path, one line>' when finished. Never wait in a loop, never poll a file for the answer."
  set -- --bg --name "$name"
  [ "$mode" = account ] || set -- "$@" --permission-mode "$mode"
  [ -n "$model" ] && set -- "$@" --model "$model"
  out=$(cd "$cwd" && CLAUDE_CONFIG_DIR=$cfg claude "$@" "$prompt" 2>&1)
  short=$(printf '%s\n' "$out" | sed -n 's/^backgrounded · \([0-9a-f]*\).*/\1/p' | head -1)
  [ -n "$short" ] || { echo "start failed: $out"; exit 1; }
  sid=$(agents "$cfg" | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const a=JSON.parse(s).find(x=>x.id===process.argv[1]);console.log(a?a.sessionId:"")})' "$short")
  printf 'cfg=%s\ncwd=%s\nsid=%s\n' "$cfg" "$cwd" "$sid" > "$w/session.env"
  date +%s > "$w/.sent"; echo 0 > "$w/.mark"
  echo "started $name ($sid) on $cfg; watch with: dispatch.sh watch $dir"
  ;;
say)
  dir=$1 name=$2; shift 2
  deliver "$dir" "$name" "$*" && echo "delivered to $name" ;;
end)
  dir=$1 name=$2; load "$dir/$name/session.env"
  CLAUDE_CONFIG_DIR=$cfg claude stop "${sid%%-*}" >/dev/null 2>&1; mv "$dir/$name/session.env" "$dir/$name/session.ended"
  echo "ended $name" ;;
status|watch)
  dir=$1; every=${DISPATCH_CHECK_SEC:-30}
  # One watcher per folder: a re-armed watch replaces the old one, so a death is resumed once, never twice.
  if [ "$cmd" = watch ]; then
    lock=$dir/.watch.pid; old=$(cat "$lock" 2>/dev/null || true)
    [ -n "$old" ] && [ "$old" != $$ ] && kill "$old" 2>/dev/null && echo "replaced the earlier watcher ($old)"
    echo $$ > "$lock"
  fi
  while :; do
    [ "$cmd" = watch ] && [ "$(cat "$lock" 2>/dev/null)" != $$ ] && exit 0
    for f in "$dir"/*/session.env; do
      [ -f "$f" ] || continue
      w=$(dirname "$f"); name=$(basename "$w"); load "$f"
      r=$(row "$cfg" "$sid"); pid=${r%% *}; st=${r#* }
      alive=no; [ "$pid" != 0 ] && [ "$pid" != '?' ] && kill -0 "$pid" 2>/dev/null && alive=yes
      if [ "$cmd" = status ]; then echo "$name alive=$alive status=$st last: $(tail -1 "$w/report.md")"; continue; fi
      # new report lines since the last pass
      seen=$(cat "$w/.seen" 2>/dev/null || echo 0); total=$(wc -l < "$w/report.md" | tr -d ' ')
      if [ "$total" -gt "$seen" ]; then
        tail -n +"$((seen + 1))" "$w/report.md" | sed -n -e "s/^QUESTION: */QUESTION $name: /p" -e "s/^DONE: */DONE $name: /p" -e "s/^PROGRESS: */PROGRESS $name: /p"
        echo "$total" > "$w/.seen"
      fi
      prev=$(cat "$w/.state" 2>/dev/null || true)
      # a worker may exit after a DONE or while its QUESTION waits; `say` wakes it, so that is not a death
      mark=$(cat "$w/.mark" 2>/dev/null || echo 0)
      settled=$(tail -n +"$((mark + 1))" "$w/report.md" | grep -cE '^(QUESTION|DONE):')
      if [ "$alive" = no ] && [ "$settled" != 0 ]; then echo waiting > "$w/.state"; continue; fi
      if [ "$alive" = no ]; then
        now=$(date +%s); n=$(awk -v t="$now" '$1>t-3600' "$w/.resumes" 2>/dev/null | wc -l | tr -d ' ')
        if [ "$n" -ge 3 ]; then [ "$prev" = gaveup ] || echo "GAVE-UP $name: died 3 times in an hour"; echo gaveup > "$w/.state"; continue; fi
        # a resumed worker takes a while to show a pid: never resume it again within 2 minutes
        last=$(tail -1 "$w/.resumes" 2>/dev/null || echo 0)
        [ $((now - last)) -lt 120 ] && continue
        echo "DIED $name"
        (cd "$cwd" && CLAUDE_CONFIG_DIR=$cfg claude --bg --resume "$sid" "You were restarted after your process died. Your conversation is intact. Re-read $w/report.md and your brief's log, then carry on from where you stopped." >/dev/null 2>&1) && echo "$now" >> "$w/.resumes" && echo "RESUMED $name"
        echo resumed > "$w/.state"; continue
      fi
      if [ "$st" = blocked ]; then [ "$prev" = blocked ] || echo "BLOCKED $name: CLAUDE_CONFIG_DIR=$cfg claude attach ${sid%%-*}"; echo blocked > "$w/.state"; continue; fi
      # idle with nothing reported since its last message: it stopped without a QUESTION or DONE
      if [ "$st" = idle ] && [ ! -f "$w/.stalled" ]; then
        mark=$(cat "$w/.mark" 2>/dev/null || echo 0); sent=$(cat "$w/.sent" 2>/dev/null || echo 0)
        since=$(tail -n +"$((mark + 1))" "$w/report.md" | grep -cE '^(QUESTION|DONE):')
        if [ "$since" = 0 ] && [ $(( $(date +%s) - sent )) -gt 300 ]; then
          echo "STALLED $name: idle with no QUESTION or DONE; nudging once"
          deliver "$dir" "$name" "You stopped without a QUESTION or DONE line. Carry on with the brief; if you are blocked, append a QUESTION line and end your turn." && touch "$w/.stalled"
        fi
      fi
      echo "$st" > "$w/.state"
    done
    [ "$cmd" = status ] && exit 0
    sleep "$every"
  done ;;
*) sed -n '2,23p' "$0"; exit 2 ;;
esac
