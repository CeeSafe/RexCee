#!/bin/sh
# What asks before it goes: a computer, and the whole configuration, in a window that nobody sees:
#   app/tests/back.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-back.XXXXXX) || exit 1
failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config REXCEE_SSH=$dir/ssh
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
printf '#!/bin/sh\necho "me@far: Permission denied (publickey)." >&2; exit 255\n' > "$dir/ssh"; chmod +x "$dir/ssh"
first='shell = /bin/sh
host far = me@far.invalid
connect-hosts = off
key f6 = host-remove
key f7 = host-next
key f8 = config-reset'
# Keys at frames, one after another.
play() {
    awk -v steps="$*" 'BEGIN { n = split(steps, s, " "); for (i = 1; i <= n; i++) { split(s[i], p, "@"); at[p[1]] = p[2] }
        printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 600; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"; if (f in at) printf ";%d:key:%s", f, at[f] } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
    sleep 6; kill $window; wait $window 2>/dev/null; window=
}
hosts() { grep -c '^host far' "$dir/config"; }
echo "$first" > "$dir/config"; "$bin" new -n here -- /bin/sh -c 'sleep 600' >/dev/null || exit 1
play 60@f7 100@f6; is "a computer does not go at once" 1 "$(hosts)"
play 60@f7 100@f6 130@enter; is "Return alone keeps it" 1 "$(hosts)"
play 60@f7 100@f6 130@up 150@enter; is "it goes when that is chosen" 0 "$(hosts)"
is "and nothing else" "$(echo "$first" | grep -v '^host far')" "$(cat "$dir/config")"
echo "$first" > "$dir/config"
play 60@f8 100@enter; is "Return alone keeps the configuration" "$first" "$(cat "$dir/config")"
play 60@f8 100@up 130@enter
is "it is set back when that is chosen" "" "$(grep -v '^ *#' "$dir/config" | grep -v '^ *$')"
is "with a copy of what there was" "$first" "$(cat "$dir/config.saved-1")"
[ $failed = 0 ] || exit 1
echo "all well"
