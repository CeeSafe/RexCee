#!/bin/sh
# Themes from files, equal splits, and a window that closes with its last session:
#   app/tests/looks.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-looks.XXXXXX) || exit 1
failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
ratios() { "$bin" api state.get 2>/dev/null | grep -o '"ratio": *[0-9.]*' | sed 's/.*: *//' | cut -c1-5 | sort | tr '\n' ' '; }
printf 'shell = /bin/sh\neven-splits = on\n' > "$dir/config"

printf 'background = #1b1030\nforeground = #e8e0ff\npalette = 1=#ff5577\ncursor-color = #ffcc00\n' > "$dir/other"
"$bin" import ghostty "$dir/other" --theme "Violet Night" >/dev/null
is "a theme is made of another terminal's file" "* Violet Night" "$(echo 'theme = violet night' >> "$dir/config"; "$bin" themes | grep Violet | sed 's/  *dark$//')"
is "one of the same name is not written over" 1 "$("$bin" import ghostty "$dir/other" --theme "Violet Night" >/dev/null 2>&1; echo $?)"
is "nor one of RexCee's" 1 "$("$bin" import ghostty "$dir/other" --theme abyss >/dev/null 2>&1; echo $?)"
is "and the configuration is well" 0 "$("$bin" config check >/dev/null; echo $?)"

"$bin" new -n three >/dev/null; "$bin" split >/dev/null; last=$("$bin" split)
is "three blocks share equally" "0.333 0.5 " "$(ratios)"
"$bin" close "$last" >/dev/null 2>&1 || "$bin" kill "$last" >/dev/null 2>&1
is "and the two that are left" "0.5 " "$(ratios)"
"$bin" split --ratio 20 >/dev/null
is "a part that was asked for is kept" "0.5 0.8 " "$(ratios)"
"$bin" server stop --forget >/dev/null; sleep 0.5

echo 'last-window = close' >> "$dir/config"
"$bin" new -n only -- /bin/sh -c "sleep 5" >/dev/null
awk 'BEGIN { printf "0:resize:1100,720;0:scale:1"; for (f = 1; f < 4000; f++) printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1" }' > "$dir/script"
CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
sleep 2; is "the window is there with its session" yes "$(kill -0 $window 2>/dev/null && echo yes)"
i=0; while kill -0 $window 2>/dev/null && [ $i -lt 50 ]; do sleep 0.2; i=$((i + 1)); done
is "and closes with it" "" "$(kill -0 $window 2>/dev/null && echo yes)"
[ $failed = 0 ] || exit 1
echo "all well"
