#!/bin/sh
# Which session and window show: the one used last after one closes and at the start, and the window that waits for its user.
#   app/tests/sessions.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-sess.XXXXXX) || exit 1; failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
printf 'shell = /bin/sh\nask-before-closing = never\nkey f6 = session-last\nkey f7 = session-close\n' > "$dir/config"
opens() {
    awk -v steps="$*" 'BEGIN { n = split(steps, all, " "); printf "0:resize:1100,720;0:scale:1;0:focus:1"
        for (f = 1; f < 6000; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
            for (i = 1; i <= n; i++) if (index(all[i], f ":") == 1) printf ";%s", all[i] } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
    i=0; while [ "$("$bin" clients 2>/dev/null | wc -l)" -lt 1 ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
}
shuts() { kill $window 2>/dev/null; wait $window 2>/dev/null; window=; }
# The session that the window shows, by its name.
shown() { "$bin" ls | sed -n "s/^s$("$bin" api client.list '{}' | grep -o '"session": *[0-9]*' | grep -o '[0-9]*' | head -1)  *//p"; }
active() { "$bin" ls | sed -n "/$1/,\$p" | grep -m1 '\* w' | grep -o 'w[0-9]*'; }
until_is() {
    what=$1; wanted=$2; shift 2; i=0
    while said=$("$@" 2>&1); [ "$said" != "$wanted" ] && [ $i -lt 60 ]; do sleep 0.1; i=$((i + 1)); done
    if [ "$said" = "$wanted" ]; then echo "ok   $what"; else echo "FAIL $what: wanted '$wanted', got '$said'"; failed=1; fi
}
for name in one two three four; do "$bin" new -n $name >/dev/null; done
opens; until_is "without a last one it begins with the first" one shown
"$bin" do session-next >/dev/null; until_is "the next one shows" two shown
"$bin" do session-before >/dev/null; until_is "and the one before" one shown
"$bin" do session-before >/dev/null; until_is "round to the last" four shown
"$bin" do session-last >/dev/null; until_is "the last used one" one shown
"$bin" do session-last >/dev/null; until_is "and back again" four shown
"$bin" do session-close >/dev/null; until_is "after one closes the last used one shows" one shown
"$bin" do session-next >/dev/null; until_is "another shows" two shown
shuts; opens; until_is "a new window begins with what showed last" two shown
p=$("$bin" api server.status | grep -o '"process": *[0-9]*' | grep -o '[0-9]*'); shuts
"$bin" server stop >/dev/null; i=0; while kill -0 "$p" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
opens; until_is "also after the server began anew" two shown

# A second window of three, in which a program waits.
first=$(active three); number=$("$bin" ls | sed -n 's/^s\([0-9]*\)  *three$/\1/p')
"$bin" api window.create '{"session":'"$number"'}' >/dev/null; second=$(active three)
if [ "$first" = "$second" ]; then echo "FAIL there is no second window"; failed=1; fi
"$bin" focus "$first" >/dev/null 2>&1 || "$bin" api window.focus '{"window":'"${first#w}"'}' >/dev/null
until_is "the first window of three is active" "$first" active three
block=$("$bin" ls | sed -n "/$second /,\$p" | grep -o ' b[0-9]*' | head -1 | tr -d ' b')
"$bin" api block.report '{"block":'"$block"',"state":"blocked"}' >/dev/null
"$bin" do session-next >/dev/null; until_is "three shows" three shown
until_is "with the window that waits" "$second" active three
"$bin" do session-last >/dev/null; until_is "away again" two shown
"$bin" api window.focus '{"window":'"${first#w}"'}' >/dev/null; until_is "the other window is active" "$first" active three
"$bin" do session-last >/dev/null; until_is "one that was seen" three shown; sleep 0.5
until_is "does not take the user along again" "$first" active three
shuts; exit $failed
