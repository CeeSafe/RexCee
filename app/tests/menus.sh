#!/bin/sh
# The menus by a secondary click, and a longer text that is written before it is sent, in a window that nobody sees:
#   app/tests/menus.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-menus.XXXXXX) || exit 1; failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
printf 'shell = /bin/sh\nask-before-closing = never\nkey f6 = write\n' > "$dir/config"
# opens STEPS…: the window, which does the steps; _ is a space in them.
opens() {
    awk -v steps="$*" 'BEGIN { n = split(steps, all, " "); printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 3000; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
            for (i = 1; i <= n; i++) if (index(all[i], f ":") == 1) { gsub("_", " ", all[i]); printf ";%s", all[i] } } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
    i=0; while [ "$("$bin" clients 2>/dev/null | wc -l)" -lt 1 ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
}
shuts() { kill $window 2>/dev/null; wait $window 2>/dev/null; window=; }
# menu X,Y: the steps of a secondary click; downs FRAME N: N times the arrow down, then Return.
menu() { echo "120:down:1,$1 122:up:1,$1"; }
downs() { f=$1; n=$2; while [ $n -gt 0 ]; do printf '%s:key:down ' $f; f=$((f + 6)); n=$((n - 1)); done; echo "$f:key:enter"; }
# until WHAT WANTED COMMAND…: what the command says becomes what is wanted, in a while.
until_is() {
    what=$1; wanted=$2; shift 2; i=0
    while said=$("$@" 2>&1); [ "$said" != "$wanted" ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
    is "$what" "$wanted" "$said"
}
# Sessions with their windows and blocks, in one line: one(w3:b1) two(w6:b4)
tree() { "$bin" ls | awk '/^s/ { if (n) printf ") "; printf "%s(", $2; n = 1; w = 0 }
    / w[0-9]/ { for (i = 1; i <= NF; i++) if ($i ~ /^w[0-9]+$/) { printf "%s%s:", w ? " " : "", $i; w = 1; c = 0 } }
    / b[0-9]/ { for (i = 1; i <= NF; i++) if ($i ~ /^b[0-9]+$/) { printf "%s%s", c ? "," : "", $i; c = 1; break } } END { print ")" }'; }
shows() { "$bin" capture -b "$1" --trim | grep -c "$2"; }
fresh() { "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; "$bin" new -n one >/dev/null; "$bin" new -n two >/dev/null; "$bin" new -n three >/dev/null; }

fresh
is "what there is" "one(w3:b1) two(w6:b4) three(w9:b7)" "$(tree)"
opens "$(menu 60,110) $(downs 130 4)"      # the window of two: read, mute, rename, join
until_is "a window's blocks go into the one that shows" "one(w3:b1,b4) three(w9:b7)" tree; shuts
fresh
opens "$(menu 60,110) $(downs 130 5) $(downs 200 2)"
until_is "a window goes to another session" "one(w3:b1) three(w9:b7 w6:b4)" tree; shuts
opens "$(menu 60,110) $(downs 130 4) $(menu 60,110 | sed 's/12\([02]\)/22\1/g') $(downs 230 3) 300:type:logs 320:key:enter"
until_is "and one of it before the other" "one(w3:b1) three(w6:b4 w9:b7)" tree; sleep 3; shuts
is "a window that does not show is renamed" 1 "$("$bin" ls | grep -c 'w[69] .*logs')"
fresh
opens "$(menu 60,110) $(downs 130 1)"; sleep 3; shuts
is "a window is marked as unread" 1 "$("$bin" ls --json | grep -o '"unread":true' | wc -l | tr -d ' ')"
opens "$(menu 60,110) $(downs 130 1)"; sleep 3; shuts
is "and as read" 0 "$("$bin" ls --json | grep -o '"unread":true' | wc -l | tr -d ' ')"
opens "$(menu 60,110) $(downs 130 2)"; sleep 3; shuts
is "a window is muted" 1 "$("$bin" ls --json | grep -o '"muted":true' | wc -l | tr -d ' ')"
opens "$(menu 60,110) 130:key:up 140:key:enter"
until_is "a window closes, by the arrow up" "one(w3:b1) three(w9:b7)" tree; shuts

fresh
opens "$(menu 60,80) $(downs 130 2) 200:type:work 220:key:enter"
until_is "a session is renamed" "one(w3:b1) work(w6:b4) three(w9:b7)" tree; shuts
opens "$(menu 60,80) $(downs 130 4)"
until_is "and goes up" "work(w6:b4) one(w3:b1) three(w9:b7)" tree; shuts
opens "$(menu 60,140) 130:key:up 140:key:enter"
until_is "a session closes" "work(w6:b4) one(w3:b1)" tree; shuts

fresh
opens "$(menu 60,110) 140:key:escape 160:type:echo_still-\$((40+2)) 170:key:enter"
until_is "after Escape the terminal has the keys" 1 shows b1 '^still-42'; shuts
opens "$(menu 60,110) 140:click:700,500 160:type:echo_again-\$((40+2)) 170:key:enter"
until_is "and after a click beside the menu" 1 shows b1 '^again-42'; shuts
opens "$(menu 600,300) $(downs 130 5)"
until_is "a block is split by its menu" 2 sh -c "\"$bin\" ls | grep -A9 one | sed '/two/,\$d' | grep -c ' b[0-9]'"; shuts
now=$("$bin" ls | sed '/two/,$d' | grep -oE ' b[0-9]+ ' | grep -v ' b1 ' | tr -d ' ')
opens "$(menu 300,300) 130:key:up 140:key:enter"
until_is "the menu of a block without the keys is for that one" "$now" \
    sh -c "\"$bin\" ls | sed '/two/,\$d' | grep -oE ' b[0-9]+ ' | tr -d ' '"; shuts

fresh
opens "120:key:f6 140:type:echo_one-\$((40+2)) 160:key:enter"
until_is "a text is written and sent with Return" 1 shows b1 '^one-42'; shuts
printf 'write-sends = command-return\n' >> "$dir/config"
opens "120:key:f6 140:type:echo_two-\$((40+2)) 150:key:enter 160:type:echo_three-\$((40+3)) 220:click:1060,690"
until_is "one of two lines with the button" 1 shows b1 '^two-42'
until_is "both of them" 1 shows b1 '^three-43'; shuts
opens "120:key:f6 140:type:echo_kept-\$((40+2)) 160:key:escape 180:type:echo_between-\$((40+2)) 190:key:enter 220:key:f6 260:click:1060,690"
until_is "what was left stays for later" 1 shows b1 '^kept-42'
is "and the terminal had the keys between" 1 "$(shows b1 '^between-42')"; shuts
# One on the terminal, and one on the text itself.
echo dropped > "$dir/note"
opens "120:key:f6 140:type:cat_ 170:drop:600,200:$dir/note 190:drop:600,600:$dir/note 220:click:1060,690"
until_is "files that are dropped go into the text" 2 shows b1 '^dropped'; shuts
exit $failed
