#!/bin/sh
# The form for the settings, clicked and typed into in a window that nobody sees; what counts is what the file has afterwards:
#   app/tests/form.sh, after `ceesafec build` in app and cli. On macOS; it takes about two minutes.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-form.XXXXXX); failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
first='# mine
shell = /bin/sh
key f5 = settings
host laptop = me@laptop.local
if system is "none"
  padding = 4
end'
# try WHAT WANTED-LINES STEPS…: opens the form, does the steps, and waits for the file to be the one before with these lines in place
# of nothing; `-LINE` is one that is to be gone.
try() {
    what=$1; wanted=$2; shift 2
    printf '%s\n' "$first" > "$dir/config"
    steps="60:key:f5 $*"
    awk -v steps="$steps" 'BEGIN { n = split(steps, all, " "); printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 700; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
            for (i = 1; i <= n; i++) if (index(all[i], f ":") == 1) { gsub("_", " ", all[i]); printf ";%s", all[i] } } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
    i=0
    while [ $i -lt "${SECONDS_FOR:-12}" ]; do
        sleep 1; i=$((i + 1))
        # One that is to change nothing is given all of the time.
        [ -n "$wanted" ] && [ "$(changes)" = "$wanted" ] && break
    done
    kill $window 2>/dev/null; wait $window 2>/dev/null; window=
    if [ "$(changes)" = "$wanted" ]; then echo "ok   $what"; else echo "FAIL $what: wanted '$wanted', got '$(changes)'"; failed=1; fi
}
changes() { printf '%s\n' "$first" | diff - "$dir/config" | sed -n 's/^> //p; s/^< /-/p' | tr '\n' '|' | sed 's/|$//'; }

"$bin" new -n here >/dev/null
try "a theme from the list" "dark-theme = Abyss" 80:click:860,150 100:key:down 120:key:enter
try "a look" "theme = light" 80:click:950,108
try "a number by its button" "font-size = 14" 80:click:958,288
try "a number that is written" "font-size = 17" 80:click:900,288 95:key:backspace 100:key:backspace 110:type:17 125:key:enter
try "one that is wrong is not kept" "" 80:click:900,288 95:key:backspace 100:key:backspace 110:type:99 125:key:enter
try "a text counts when it is left, also with Done" "font-size = 17" 80:click:900,288 95:key:backspace 100:key:backspace 110:type:17 125:click:950,55
try "but not with Escape" "" 80:click:900,288 95:key:backspace 100:key:backspace 110:type:17 125:key:escape
try "a switch" "cursor-blink = on" 80:click:946,468
try "a choice" "cursor = bar" 80:click:871,426
try "a change is undone" "" 80:click:871,426 110:click:889,55
try "a key" "key ctrl-shift-d = none|key ctrl-alt-shift-d = split-right" 80:type:split_right 100:click:500,104 115:click:351,150 130:click:568,150
try "one that is taken is not taken over at once" "" \
    80:type:split_right 100:click:500,104 115:click:490,150 125:key:backspace 135:type:t 150:click:568,150
try "but when that is wanted" "key ctrl-shift-d = none|key ctrl-shift-t = split-right" \
    80:type:split_right 100:click:500,104 115:click:490,150 125:key:backspace 135:type:t 150:click:568,150 175:click:568,150
try "another computer" "host mini = me@mini" \
    80:click:162,262 100:click:380,226 110:type:mini 125:click:600,226 135:type:me@mini 150:click:775,226
try "one is not removed at once" "" 80:click:162,262 100:click:937,124
try "but at the second press" "-host laptop = me@laptop.local" 80:click:162,262 100:click:937,124 120:click:937,124
try "a colour" "dark.paper = #202020" 80:click:152,326 100:click:920,166 110:key:end \
    112:key:backspace 114:key:backspace 116:key:backspace 118:key:backspace 120:key:backspace 122:key:backspace 135:type:202020 150:key:enter
[ -s "$dir/config.before" ] && [ "$(cat "$dir/config.before")" = "$first" ] && echo "ok   the file from before is beside it" ||
    { echo "FAIL the file from before is beside it"; failed=1; }
is=$("$bin" config check | grep -c "nothing is wrong"); [ "$is" = 1 ] && echo "ok   the file is right" || { echo "FAIL the file is right"; failed=1; }
exit $failed
