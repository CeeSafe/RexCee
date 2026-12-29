#!/bin/sh
# What blocks run and listen on, the server that is started anew, the diagnosis and the guide for agents:
#   app/tests/runs.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-runs.XXXXXX) || exit 1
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
server() { "$bin" server status 2>/dev/null | tr -d ' \n' | sed 's/.*"process":\([0-9]*\).*/\1/'; }
# Whether another server than this one runs.
is_new() { now=$(server); if [ -n "$now" ] && [ "$now" != "$1" ]; then echo new; else echo same; fi; }
sessions() { "$bin" ls | grep -c "^s"; }
# opened STEPS…: a window that takes FRAME:STEP.
opened() {
    awk -v steps="$*" 'BEGIN { n = split(steps, all, " "); printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 5000; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
            for (i = 1; i <= n; i++) if (index(all[i], f ":") == 1) printf ";%s", all[i] } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
}
shut() { kill $window 2>/dev/null; wait $window 2>/dev/null; window=; }
printf 'shell = /bin/sh\nfont-size = 15\nkey f5 = server-restart\nnonsense\n' > "$dir/config"

"$bin" new -n work >/dev/null
port=$((20000 + $$ % 20000))
serves=$("$bin" run -n serves --no-focus -- sh -c "sh -c 'nc -l 127.0.0.1 $port; true'; true")
heard() { "$bin" ports | grep -c "^ *$port  $serves .*127.0.0.1\$"; }
until_is "a port that a program listens on is found" 1 heard
is "with the programs that lead to it" 1 "$("$bin" programs -b "$serves" | grep -c "nc  :$port")"
is "each below the one that started it" 1 "$("$bin" programs -b "$serves" | tail -1 | grep -c '    nc')"
is "a shell alone listens on nothing" 0 "$("$bin" programs -b b1 | grep -c :)"

told=$("$bin" diagnose)
has() { echo "$told" | grep -c "$1"; }
is "the diagnosis has the version" 1 "$(has '^RexCee  ')"
is "and what is wrong" 1 "$(has 'line 4')"
is "and which settings are others" 1 "$(has 'shell, font-size\|font-size, shell\|font-size')"
is "but no path or name" 0 "$(has "$dir\|$(id -un)\|serves\|/bin/sh")"

mkdir "$dir/skills"
"$bin" guide --into "$dir/skills" >/dev/null; is "the guide is written for agents" "name: rexcee" "$(sed -n 2p "$dir/skills/rexcee/SKILL.md")"
"$bin" guide --into "$dir/skills" >/dev/null; is "and again" 0 $?
echo mine > "$dir/skills/rexcee/SKILL.md"; "$bin" guide --into "$dir/skills" 2>/dev/null; is "but not over another's" "1 mine" "$? $(cat "$dir/skills/rexcee/SKILL.md")"
"$bin" guide --into "$dir/none" 2>/dev/null; is "nor where no folder is" 1 $?

was=$(server); "$bin" server restart >/dev/null; is "the server starts anew" "0 new" "$? $(is_new "$was")"
is "with its sessions" 1 "$(sessions)"
was=$(server); "$bin" send -b b1 --enter "$bin server restart"
until_is "from one of its own blocks too" new is_new "$was"
is "with its sessions again" 1 "$(sessions)"

was=$(server)
opened 80:key:f5 110:key:enter
sleep 4; is "Return alone does not restart it in the window" same "$(is_new "$was")"
shut
opened 80:key:f5 100:key:up 120:key:enter
until_is "but the other answer does" new is_new "$was"
clients() { "$bin" clients | grep -c "looks at s"; }
until_is "and the window is connected again" 1 clients
is "to the same session" 1 "$(sessions)"
shut
[ $failed = 0 ] && echo "all well"
exit $failed
