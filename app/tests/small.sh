#!/bin/sh
# Folders used lately and the chosen socket of an ssh agent, in a window that nobody sees:
#   app/tests/small.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(cd "$(mktemp -d /tmp/rexcee-small.XXXXXX)" && pwd -P) || exit 1
failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
recent() { "$bin" api folder.recent 2>/dev/null | grep -o "$dir/[a-z]*" | sed 's/.*\///' | tr '\n' ' '; }
folders() { "$bin" api state.get 2>/dev/null | grep -o "\"folder\": *\"$dir/[a-z]*" | sed 's/.*\///' | sort | tr '\n' ' '; }
mkdir "$dir/one" "$dir/two" "$dir/three"
printf 'shell = /bin/sh\nssh-agent = %s/agent\nkey f6 = folder-recent\n' "$dir" > "$dir/config"

"$bin" new -n here --folder "$dir/one" -- /bin/sh -c "echo \"agent \$SSH_AUTH_SOCK\" > '$dir/told'; sleep 600" >/dev/null || exit 1
sleep 5
is "blocks have the agent that was chosen" "agent $dir/agent" "$(cat "$dir/told")"
is "the folder of a block is noted" "one " "$(recent)"
"$bin" new -n there --folder "$dir/two" -- /bin/sh -c "sleep 600" >/dev/null; sleep 5
is "the last is the first" "two one " "$(recent)"
"$bin" new -n brief --folder "$dir/three" -- /bin/sh -c "sleep 1" >/dev/null; sleep 5
is "one that a block did not stay in is not noted" "two one " "$(recent)"

awk 'BEGIN { printf "0:resize:1100,720;0:scale:1"; for (f = 1; f < 700; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
    if (f == 60) printf ";60:key:f6"; if (f == 110) printf ";110:type:one"; if (f == 130) printf ";130:key:enter" } }' > "$dir/script"
CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
sleep 7; kill $window; wait $window 2>/dev/null; window=
is "a window in one of them" "one one two " "$(folders)"

rmdir "$dir/two" 2>/dev/null
is "one that is gone is not listed" "one " "$(recent)"
echo 'recent-folders = off' >> "$dir/config"; "$bin" config reload >/dev/null 2>&1 || "$bin" config >/dev/null
is "they are forgotten when that is off" "" "$(recent)"
[ $failed = 0 ] || exit 1
echo "all well"
