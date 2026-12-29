#!/bin/sh
# Several windows of the app: a new one, a session and a window that go to another, and how they close:
#   app/tests/windows.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-windows.XXXXXX) || exit 1
failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
until_is() {
    what=$1; wanted=$2; shift 2; i=0
    while [ "$("$@" 2>/dev/null)" != "$wanted" ] && [ $i -lt 60 ]; do sleep 0.2; i=$((i + 1)); done
    is "$what" "$wanted" "$("$@" 2>/dev/null)"
}
json() { "$bin" api "$1" 2>/dev/null; }
# The numbers of the app's windows, and how many there are.
windows() { json client.list | python3 -c 'import json,sys; print(*[c["client"] for c in json.load(sys.stdin)])'; }
count() { windows | wc -w | tr -d ' '; }
last() { windows | awk '{ print $NF }'; }
# The blocks that a window shows.
shows() { json client.list | python3 -c 'import json,sys; print(*[b for c in json.load(sys.stdin) if c["client"] == int(sys.argv[1]) for b in c["shows"]])' "$1"; }
sessions() { json state.get | python3 -c 'import json,sys; print(len(json.load(sys.stdin)["sessions"]))'; }
# In how many windows each session is.
tabs() { json state.get | python3 -c 'import json,sys; print(*[len(s["windows"]) for s in json.load(sys.stdin)["sessions"]])'; }
alive() { kill -0 $window 2>/dev/null && echo yes || echo no; }

cat > "$dir/config" <<END
shell = /bin/sh
END
"$bin" new -n here -- cat >/dev/null
"$bin" run -- cat >/dev/null 2>&1
awk 'BEGIN { printf "0:resize:1100,720;0:scale:1"; for (f = 1; f < 9000; f++) printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1" }' > "$dir/script"
CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
until_is "one window at first" 1 count
main=$(last); before=$(sessions)

"$bin" do -C "$main" app-window-new
until_is "another window opens" 2 count
until_is "with a session of its own" $((before + 1)) sessions
new=$(last)
"$bin" do -C "$new" app-window-close
until_is "it closes" 1 count
is "its session stays" $((before + 1)) "$(sessions)"

"$bin" do -C "$main" session-out
until_is "a session shows in another window" 2 count
until_is "the same one in both" "$(shows "$main")" shows "$(last)"
is "and no session was made" $((before + 1)) "$(sessions)"
"$bin" do -C "$(last)" app-window-close; until_is "that one closes too" 1 count

was=$(tabs)
"$bin" do -C "$main" window-out
until_is "a window goes to another" 2 count
until_is "into a new session" $((before + 2)) sessions
echo "     sessions had $was windows, now $(tabs)"
"$bin" do -C "$(last)" session-close; until_is "a window closes with its session" 1 count
is "and the app stays" yes "$(alive)"

for i in 1 2 3 4 5 6 7; do "$bin" do -C "$main" app-window-new; done
until_is "there are five beside the first at most" 6 count
"$bin" do -C "$main" app-window-close; sleep 1
is "the app stays while others are open" yes "$(alive)"
for one in $(windows); do [ "$one" = "$main" ] || "$bin" do -C "$one" app-window-close; done
until_is "and ends with the last of them" no alive
exit $failed
