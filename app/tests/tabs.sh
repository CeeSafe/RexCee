#!/bin/sh
# Sessions that stay without windows, titles that programs give, and the quick terminal here and on another computer:
#   app/tests/tabs.sh, after `ceesafec build` in app and cli. The servers and configurations are its own, in a temporary folder.
# Nothing is shown. The other computer is a second server, which a script in the place of ssh leads to.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(cd "$(mktemp -d /tmp/rexcee-tabs.XXXXXX)" && pwd -P) || exit 1
failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config REXCEE_SSH=$dir/ssh
unset REXCEE_BLOCK
far() { REXCEE_SOCKET=$dir/far "$bin" "$@"; }
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; far server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
until_is() {
    what=$1; wanted=$2; shift 2; i=0
    while [ "$("$@" 2>/dev/null)" != "$wanted" ] && [ $i -lt 60 ]; do sleep 0.2; i=$((i + 1)); done
    is "$what" "$wanted" "$("$@" 2>/dev/null)"
}
# Each session with how many windows it has.
tabs() { "$bin" api state.get | python3 -c 'import json,sys; print(*[s["label"] + ":" + str(len(s["windows"])) for s in json.load(sys.stdin)["sessions"]])'; }
heading() { "$bin" api state.get | python3 -c 'import json,sys; print(*[b.get("heading", "none") for b in json.load(sys.stdin)["blocks"]])'; }
labels() { python3 -c 'import json,sys; print(*[s["label"] for s in json.load(sys.stdin)["sessions"]])'; }
near_labels() { "$bin" api state.get | labels; }
far_labels() { far api state.get | labels; }
printf '#!/bin/sh\nREXCEE_SOCKET=%s/far exec "%s" pipe\n' "$dir" "$bin" > "$dir/ssh"; chmod +x "$dir/ssh"
printf 'shell = /bin/sh\nempty-sessions = on\nhost away = me@away.example\n' > "$dir/config"

"$bin" new -n one -- /bin/sh -c 'exec sleep 600' >/dev/null
block=$("$bin" ls | grep -o 'b[0-9][0-9]*' | head -1)
"$bin" close "$block"
until_is "a session stays without windows" "one:0" tabs
"$bin" run -s one --no-focus -- /bin/sh -c 'printf "\033]0;the \001title\007"; exec sleep 600' >/dev/null
until_is "and gets another" "one:1" tabs
until_is "a program's title is told, without signs that cannot be shown" "the title" heading
"$bin" close one
until_is "a session that is closed goes" "" tabs
"$bin" new -n two -- /bin/sh -c 'exit 0' >/dev/null
until_is "one whose program ended stays too" "two:0" tabs
"$bin" close two
until_is "an empty one can be closed" "" tabs

"$bin" new -n here -- /bin/sh -c 'exec sleep 600' >/dev/null
awk 'BEGIN { printf "0:resize:1100,720;0:scale:1"; for (f = 1; f < 6000; f++) printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1" }' > "$dir/script"
start() { CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!; sleep 2; }
start
"$bin" do quick >/dev/null
until_is "the quick terminal has its session here" "here Quick" near_labels
kill $window; wait $window 2>/dev/null; window=
"$bin" close Quick
echo 'quick-host = away' >> "$dir/config"; far new -n there -- /bin/sh -c 'exec sleep 600' >/dev/null
start
"$bin" do quick >/dev/null
until_is "or on another computer" "there Quick" far_labels
is "and then none here" "here" "$(near_labels)"
kill $window; wait $window 2>/dev/null; window=
[ $failed = 0 ] || exit 1
echo "all well"
