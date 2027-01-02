#!/usr/bin/env bash
# Run every fixture through screen-measure.mjs and compare with what it must say.
# Each case: name, fixture, size, exit code wanted, a text the output must hold ("-" for none), extra arguments.
# Uses its own browser session and closes only that one. Needs node and agent-browser.
# Run it on the M1 Max, not on the laptop: ssh m1mac, then bash check-fixtures.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
session="sr-fixtures-$$"
limit="${CASE_SECONDS:-90}"   # one case may take this long; a hung browser fails the case instead of the run
pass=0; fail=0
cleanup() { perl -e 'alarm shift; exec @ARGV' 20 agent-browser --session "$session" close >/dev/null 2>&1; }
trap cleanup EXIT

t() {
  local name="$1" fixture="$2" size="$3" want="$4" text="$5"; shift 5
  local out code
  out="$(perl -e 'alarm shift; exec @ARGV' "$limit" node "$here/screen-measure.mjs" --session "$session" --size "$size" --url "file://$here/fixtures/$fixture" "$@" 2>&1)"; code=$?
  if [ "$code" = 142 ]; then out="TIMED OUT after ${limit}s: the browser did not answer"; cleanup; fi
  local ok=1
  [ "$code" = "$want" ] || ok=0
  if [ "$text" != "-" ]; then printf '%s' "$out" | grep -qF -- "$text" || ok=0; fi
  if [ "$ok" = 1 ]; then pass=$((pass+1)); echo "ok    $name"; else fail=$((fail+1)); echo "FAIL  $name (exit $code, wanted $want, text: $text)"; printf '%s\n' "$out" | sed 's/^/        /'; fi
}

# the good page stays good
t "good page, phone"                good.html      390x844  0 "RESULT: every measured check passes"
t "good page, short laptop"         good.html      1351x625 0 "RESULT: every measured check passes"
t "good page, short phone"          good.html      375x553  0 "RESULT: every measured check passes"
# old fixtures
t "bad page fails"                  bad.html       390x844  1 "FAIL"
t "empty page is not a pass"        empty.html     390x844  3 "NOTHING TO MEASURE"
t "fixed bar hides the last line"   fixedbar.html  390x844  1 "a fixed bar" --scrolls
# 1 sticky action bar is in the flow
t "1 sticky bar: gap is the padding" stickybar.html 390x844 0 "RESULT: every measured check passes"
# 2 hidden radios of a tab control
t "2 hidden radios are not measured" tabs.html     390x844  0 "RESULT: every measured check passes"
# 3 a block centred between logo and button
t "3 block centred passes"          formcentred.html 390x844 0 "block centred between neighbours" --form .mid
t "3 block at the top fails"        formtop.html   390x844  1 "block centred between neighbours" --form .mid
# 4 a disabled button is not covered
t "4 disabled button passes"        disabled.html  390x844  0 "disabled"
t "4 an overlay still fails"        covered.html   390x844  1 "points covered"
# 6 a scrolling page asks for two pictures
t "6 scroll hint"                   fixedbar.html  390x844  1 "take two pictures" --scrolls
# 7 fonts, styles, pictures that did not load
t "7 failed assets fail"            assets.html    390x844  1 "fonts, styles, pictures loaded"
# 8 a toast over the content
t "8 toast is named"                toast.html     390x844  0 "LOOK: a message or toast"
# 12 the state meant
t "12 state found"                  good.html      390x844  0 "the state meant is shown" --expect "Mobile number"
t "12 state missing fails"          good.html      390x844  1 "NOT FOUND" --expect "Enter the code"
# 13 the top can be reached
t "13 cut-off top fails"            cutoff.html    390x844  1 "no scroll brings it back" --scrolls
t "13 good page top reachable"      good.html      1351x625 0 "top of the page reachable"
# round 2: false alarms that must stay gone, and the real faults beside them that must still fail
t "R2-1 smooth scroll: gap is 28.4"   smoothscroll.html 390x500 0 "28.4px" --scrolls
t "R2-2 prefix, eye, centred title" prefixfields.html 390x844 0 "RESULT: every measured check passes"
t "R2-3 hidden label, overlay input" otp.html       390x844  0 "RESULT: every measured check passes"
t "R2-4 plain-text Back button"     ghostback.html 390x844  0 "RESULT: every measured check passes"
t "R2-5 24 and 30 px at desktop"    taps-desktop.html 1351x625 0 "LOOK: 3 controls are under 40"
t "R2-5 30 px tab fails on a phone" taps-desktop.html 390x844 1 "tap size"
t "R2-5 20 px control fails at desktop" bad.html    1351x625 1 "a.tiny 20"
t "R2 real: left-aligned title vs field" bad.html   390x844  1 "same edges"

echo "$pass passed, $fail failed"
[ "$fail" = 0 ]
