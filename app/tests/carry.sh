#!/bin/sh
# Windows, blocks and sessions that the pointer carries to another place, in a window that nobody sees; what counts is what the server
# has afterwards:
#   app/tests/carry.sh, after `ceesafec build` in app and cli.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-carry.XXXXXX); failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
printf 'shell = /bin/sh\n' > "$dir/config"
# Each block is called by its label: "session: window's blocks / window's blocks; …", a split as [a|b] beside and [a-b] below.
places() {
    "$bin" ls --json | python3 -c '
import json, sys
s = json.load(sys.stdin); names = {b["id"]: b["label"] for b in s["blocks"]}
def tree(t): return names[t["block"]] if "block" in t else "[" + tree(t["before"]) + ("|" if t["direction"] == "horizontal" else "-") + tree(t["after"]) + "]"
print("; ".join(x["label"] + ": " + " / ".join(tree(w["layout"]) for w in x["windows"]) for x in s["sessions"]))'
}
# try WHAT WANTED FROM TO: a, b in a split, then c, d in windows of session one; e in session two. Session one shows.
try() {
    what=$1; wanted=$2; from=$3; to=$4
    "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3
    "$bin" new -n one --label a -- sleep 900 >/dev/null
    "$bin" run --label c -- sleep 900 >/dev/null; "$bin" run --label d -- sleep 900 >/dev/null
    "$bin" split -b a --label b -- sleep 900 >/dev/null
    "$bin" new -n two --no-focus --label e -- sleep 900 >/dev/null
    before=$(places)
    steps="${5:-} 90:move:$from 95:down:0,$from 105:move:600,300 115:move:$to 125:up:0,$to"
    awk -v steps="$steps" 'BEGIN { n = split(steps, all, " "); printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 900; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
            for (i = 1; i <= n; i++) if (index(all[i], f ":") == 1) printf ";%s", all[i] } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
    i=0
    while [ $i -lt "${SECONDS_FOR:-6}" ]; do
        sleep 1; i=$((i + 1))
        [ "$wanted" != "$before" ] && [ "$(places)" = "$wanted" ] && break
    done
    kill $window 2>/dev/null; wait $window 2>/dev/null; window=
    if [ "$(places)" = "$wanted" ]; then echo "ok   $what"; else echo "FAIL $what: wanted '$wanted', got '$(places)' from '$before'"; failed=1; fi
}

# The tabs are at 247, 299 and 351; the rows in the sidebar 28 apart from 51 on, session two at 135.
try "a tab goes behind another" "one: c / [a|b] / d; two: e" 238,18 315,18
try "a tab goes before another" "one: d / [a|b] / c; two: e" 340,18 226,18
try "one that is let go where it was stays" "one: [a|b] / c / d; two: e" 238,18 226,18
try "beside the tabs it goes to the end" "one: c / d / [a|b]; two: e" 238,18 600,18
try "a row goes behind another" "one: c / [a|b] / d; two: e" 80,51 80,87
try "a window goes to another session's row" "one: [a|b] / d; two: e / c" 80,79 80,135
try "and beside a window there" "one: [a|b] / d; two: c / e" 80,79 80,155
try "a session goes before another" "two: e; one: [a|b] / c / d" 60,135 60,12
try "a block goes to the side of another" "one: [b|a] / c / d; two: e" 300,48 1060,400
try "and under it" "one: [b-a] / c / d; two: e" 300,48 880,690
try "in the middle they change places" "one: [b|a] / c / d; two: e" 300,48 880,380
try "a block goes into another window" "one: b / [c|a] / d; two: e" 300,48 290,18
try "a block gets a window beside the tabs" "one: b / a / c / d; two: e" 300,48 600,18
try "a block gets a window in another session" "one: b / c / d; two: e / a" 300,48 80,135
try "a window's block goes beside one that shows" "one: [[c|a]|b] / d; two: e" 290,18 230,400
try "a window does not go into itself" "one: [a|b] / c / d; two: e" 238,18 230,400
exit $failed
