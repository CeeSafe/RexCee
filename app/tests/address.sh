#!/bin/sh
# Addresses that the system opens with another start of the program, as Windows and Linux do:
#   app/tests/address.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; app=$root/app/out/rexcee_app; window=
dir=$(mktemp -d /tmp/rexcee-address.XXXXXX) || exit 1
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
# The session that the app's window shows, and how many windows there are.
shows() { "$bin" api client.list | python3 -c 'import json,sys; print(*[c["session"] for c in json.load(sys.stdin)])'; }
count() { "$bin" api client.list | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))'; }
# visit ADDRESS…: another start of the program, which is to end by itself.
visit() { "$app" --address "$@" & other=$!; i=0; while kill -0 $other 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done; kill $other 2>/dev/null && echo stays || echo ends; }

printf 'shell = /bin/sh\n' > "$dir/config"
one=$("$bin" new -n one -- cat | tr -dc 0-9); two=$("$bin" new -n "two words" -- cat | tr -dc 0-9)
# The first block of that session.
block=$("$bin" api state.get | python3 -c 'import json,sys; print(min(b["id"] for b in json.load(sys.stdin)["blocks"]))')
awk 'BEGIN { printf "0:resize:1100,720;0:scale:1"; for (f = 1; f < 9000; f++) printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1" }' > "$dir/script"
export CEESAFE_WINDOW_SCRIPT=$dir/script
"$app" --address "rexcee://block/b$block" & window=$!
until_is "a first start shows what its address names" "$one" shows
is "the next has the open window show it, and ends" ends "$(visit "rexcee://session/two%20words")"
until_is "that shows it" "$two" shows
is "what stands behind the address does not count" ends "$(visit "rexcee://block/$block" --server)"
until_is "but the address does" "$one" shows
is "there is one window" 1 "$(count)"
is "an address of another kind opens a window" stays "$(visit "https://example.org/")"
exit $failed
