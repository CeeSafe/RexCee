#!/bin/sh
# Blocks in no window, names of connected windows, and RexCee's own terminal type:
#   app/tests/apart.sh, after `ceesafec build` in app and cli. The server, the configuration and the list of terminals are its own.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-apart.XXXXXX) || exit 1
failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config TERMINFO=$dir/terminals
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { if "$bin" ls | grep -q "$1"; then echo yes; else echo no; fi; }
behind() { "$bin" ls | sed -n '/^in the background/,$p' | grep -c ' b[0-9]'; }
printf 'shell = /bin/sh\nterminal-type = xterm-rexcee\nkey f6 = block-aside\n' > "$dir/config"

"$bin" new -n here -- /bin/sh -c "echo \$TERM > '$dir/term'; sleep 600" >/dev/null || exit 1
sleep 1
is "a terminal type that is not known is not used" xterm-256color "$(cat "$dir/term")"
mkdir "$dir/terminals"
is "it is made known" "xterm-rexcee is known there" "$("$bin" terminfo --install)"
mkdir "$dir/fake" "$dir/there"
printf '#!/bin/sh\nfor last; do :; done\nTERMINFO=%s exec /bin/sh -c "$last"\n' "$dir/there" > "$dir/fake/ssh"; chmod +x "$dir/fake/ssh"
is "also to another computer" "xterm-rexcee is known there" "$(PATH=$dir/fake:$PATH "$bin" terminfo --install --host me@there)"
is "which has it then" 1 "$(find "$dir/there" -name xterm-rexcee | grep -c .)"
is "and says what the terminal can" "[9m" "$(tput -T xterm-rexcee smxx 2>/dev/null | tr -d '\033')"
"$bin" run -s here -- /bin/sh -c "echo \$TERM > '$dir/term'; sleep 600" >/dev/null; sleep 1
is "then new blocks have it" xterm-rexcee "$(cat "$dir/term")"

behind=$("$bin" run --background --label quiet -- /bin/sh -c "echo from behind; read line; echo got \$line; sleep 600")
sleep 1
is "a program runs in no window" 1 "$(behind)"
is "what it shows can be read" "from behind" "$("$bin" capture -b "$behind" | head -1)"
"$bin" send -b "$behind" hello >/dev/null; "$bin" send-key -b "$behind" enter >/dev/null; sleep 1
is "and it can be typed to" yes "$("$bin" capture -b "$behind" | grep -q 'got hello' && echo yes)"
is "what needs a window is refused" 1 "$("$bin" zoom -b "$behind" >/dev/null 2>&1; echo $?)"
is "another waits for its end" 3 "$("$bin" run --background --wait -- /bin/sh -c 'exit 3' > "$dir/failed"; echo $?)"
is "one that failed at once stays, to be read" 2 "$(behind)"
"$bin" close "$(cat "$dir/failed")"
"$bin" bring quiet -s here >/dev/null
is "it is brought into a window" 0 "$(behind)"
is "with its program" yes "$("$bin" capture -b "$behind" | grep -q 'got hello' && echo yes)"
"$bin" background -b "$behind"
is "and sent back" 1 "$(behind)"
"$bin" close "$behind"
is "and closed" 0 "$(behind)"

awk 'BEGIN { printf "0:resize:1100,720;0:scale:1"; for (f = 1; f < 4000; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
    if (f == 60) printf ";60:key:f6" } }' > "$dir/script"
CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
sleep 4
is "the window's command sends one there" 1 "$(behind)"
id=$("$bin" clients | head -1 | cut -d' ' -f1)
is "a window has its computer's name" "$(hostname -s)" "$("$bin" clients | head -1 | sed 's/^[0-9]*  \([^ ]*\)  .*/\1/')"
"$bin" rename "c$id" desk
is "and another when the user wants" 1 "$("$bin" clients | grep -c '  desk  ')"
is "by which it is told to do something" 0 "$("$bin" do -C desk window-new >/dev/null 2>&1; echo $?)"
is "a name that nobody has is refused" 1 "$("$bin" do -C attic window-new >/dev/null 2>&1; echo $?)"
is "and a number is no name" 1 "$("$bin" rename "c$id" 7 >/dev/null 2>&1; echo $?)"
kill $window; wait $window 2>/dev/null; window=

"$bin" server stop >/dev/null; sleep 1; "$bin" server start >/dev/null 2>&1; "$bin" ls >/dev/null; sleep 1
is "after a restart the windows are there" yes "$(has here)"
is "and nothing in the background" 0 "$(behind)"
[ $failed = 0 ] || exit 1
echo "all well"
