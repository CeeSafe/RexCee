#!/bin/sh
# Connections that end under a window that nobody sees, with a stand-in for ssh that can be cut off:
#   app/tests/again.sh, after `ceesafec build` in app and cli. On macOS; it takes about a minute.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-again.XXXXXX); failed=0
export REXCEE_SSH=$dir/ssh REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
far() { REXCEE_SOCKET=$dir/far "$bin" "$@"; }
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
tries() { wc -l < "$dir/tries" | tr -d ' '; }
trap 'kill $window 2>/dev/null; far server stop >/dev/null 2>&1; "$bin" server stop >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
# It ends a while after its last word: that is waited for, as how it ends tells whether to try again.
cat > "$dir/ssh" <<END
#!/bin/sh
echo try >> $dir/tries
[ -e $dir/cut ] && { cat $dir/cut >&2; exec 1>&- 2>&-; sleep 0.3; exit 255; }
exec 3<&0
REXCEE_SOCKET=$dir/far $bin pipe <&3 & pipe=\$!
exec 3<&-
while kill -0 \$pipe 2>/dev/null; do
    [ -e $dir/cut ] && { kill \$pipe; wait \$pipe 2>/dev/null; cat $dir/cut >&2; exec 1>&- 2>&-; sleep 0.3; exit 255; }
    sleep 0.1
done
wait \$pipe
END
chmod +x "$dir/ssh"
printf 'shell = /bin/sh\nkeep-sessions = nothing\nhost far = me@far\n' > "$dir/config"
# Its frames end soon after the click, and then the window draws only when it is asked to, as one that nobody touches does.
awk 'BEGIN { printf "0:resize:1100,720;0:scale:1"; for (f = 1; f < 120; f++) printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1" }' > "$dir/near.script"
sed 's/;100:scale:1;/;100:scale:1;100:click:60,47;/' "$dir/near.script" > "$dir/far.script"
begin() {
    kill $window 2>/dev/null; wait $window 2>/dev/null
    rm -f "$dir/cut"; : > "$dir/tries"
    CEESAFE_WINDOW_SCRIPT=$dir/$1.script "$root/app/out/rexcee_app" & window=$!
}
# How many are connected, without the one that asks.
at() { echo $(($(REXCEE_SOCKET=$dir/$1 "$bin" server status 2>/dev/null | sed -n 's/.*"clients":\([0-9]*\).*/\1/p') - 1)); }
until_at() { i=0; while [ "$(at "$1")" != "$2" ] && [ $i -lt 80 ]; do sleep 0.2; i=$((i + 1)); done; at "$1"; }

far new -n there >/dev/null
begin far; is "the window reaches the other computer" 1 "$(until_at far 1)"; sleep 1
echo "ssh: connect to host far port 22: Network is down" > "$dir/cut"; sleep 5
is "it tries again, and waits longer each time" 3 "$(tries)"
rm "$dir/cut"; is "it is back when the network is" 1 "$(until_at far 1)"
is "with what was there and no more" 1 "$(far ls | grep -c '^s')"

begin far; until_at far 1 >/dev/null; sleep 1
echo "me@far: Permission denied (publickey)." > "$dir/cut"; sleep 5
is "a key that is refused is not tried again" 1 "$(tries)"

begin far; until_at far 1 >/dev/null; sleep 1; far server stop >/dev/null; sleep 5
is "a server that was stopped there" 1 "$(tries)"
is "is not started" 1 "$(far server status >/dev/null 2>&1; echo $?)"

"$bin" server stop >/dev/null 2>&1; "$bin" new -n here >/dev/null
begin near; is "the window reaches this computer's server" 1 "$(until_at near 1)"; sleep 1
"$bin" server stop >/dev/null; sleep 3
is "which is not started once it was stopped" 1 "$("$bin" server status >/dev/null 2>&1; echo $?)"
"$bin" new -n anew >/dev/null; is "but found when it runs again" 1 "$(until_at near 1)"
is "with its one session" 1 "$("$bin" ls | grep -c '^s')"

echo 'connect-hosts = on' >> "$dir/config"; far server status >/dev/null 2>&1 || far new -n there >/dev/null
begin near; is "all computers are connected at the start, if wanted" "1 1" "$(until_at near 1) $(until_at far 1)"
exit $failed
