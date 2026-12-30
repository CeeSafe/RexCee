#!/bin/sh
# What ssh asks, in a window that nobody sees, with a real sshd that this user runs on this computer alone: app/tests/asks.sh, after
# `ceesafec build` in app and cli. It needs OpenSSH of 8.4 or later. Only processes that it started are stopped, each by its number.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=; daemon=
dir=$(mktemp -d /tmp/rexcee-asks.XXXXXX) || exit 1
port=${PORT:-24967}; failed=0
export HOME=$dir/home REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config REXCEE_SSH=$dir/ssh SHELL=/bin/sh
unset REXCEE_BLOCK SSH_AUTH_SOCK DISPLAY SSH_ASKPASS SSH_ASKPASS_REQUIRE
mkdir -p "$HOME"
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
far() { REXCEE_SOCKET=$dir/far REXCEE_CONFIG=$dir/farconfig "$bin" "$@"; }
real() { ssh -F none -o ControlPath="$1" -O "$2" x 2>/dev/null; }
leave() { for s in "$dir"/ssh-*; do [ -S "$s" ] && real "$s" exit; done; }
finish() {
    [ -z "$window" ] || kill "$window" 2>/dev/null
    leave; "$bin" server stop --forget >/dev/null 2>&1; far server stop --forget >/dev/null 2>&1
    [ -z "$daemon" ] || kill "$daemon"; sleep 0.3; [ -n "$KEEP" ] || rm -rf "$dir"
}
trap finish EXIT
ssh-keygen -q -t ed25519 -N '' -C host -f "$dir/host"
ssh-keygen -q -t ed25519 -N 'open sesame' -C key -f "$dir/key"
cp "$dir/key.pub" "$dir/authorized"
cat > "$dir/sshd" <<END
ListenAddress 127.0.0.1
Port $port
HostKey $dir/host
PidFile none
AuthorizedKeysFile $dir/authorized
StrictModes no
UsePAM no
PasswordAuthentication no
SetEnv REXCEE_SOCKET=$dir/far REXCEE_CONFIG=$dir/farconfig
END
"$(command -v sshd || echo /usr/sbin/sshd)" -D -e -f "$dir/sshd" 2> "$dir/log" & daemon=$!
cat > "$dir/ssh" <<END
#!/bin/sh
echo "\$*" >> $dir/calls
exec ssh -F none -i $dir/key -o IdentitiesOnly=yes -o UserKnownHostsFile=$dir/known -p $port "\$@"
END
chmod +x "$dir/ssh"
me=$(id -un)@127.0.0.1
printf 'shell = /bin/sh\nhost far = %s %s\nkey f7 = host-next\n%s\n' "$me" "$bin" "$MORE" > "$dir/config"; echo 'shell = /bin/sh' > "$dir/farconfig"
# Steps at frames, one after another. There are some 500 in a second.
play() {
    awk -v steps="$*" 'BEGIN { n = split(steps, s, " "); for (i = 1; i <= n; i++) { split(s[i], p, "@"); gsub("_", " ", p[2]); at[p[1]] = p[2] }
        printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 8000; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"; if (f in at) printf ";%d:%s", f, at[f] } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
}
shut() { kill $window; wait $window 2>/dev/null; window=; }
at() { echo $(($(far server status 2>/dev/null | sed -n 's/.*"clients":\([0-9]*\).*/\1/p') - 1)); }
until_at() { i=0; while [ "$(at)" != "$1" ] && [ $i -lt "${2:-40}" ]; do sleep 0.2; i=$((i + 1)); done; at; }
logins() { grep -c '^Accepted' "$dir/log"; }
settle() { leave; sleep 0.5; }
far new -n there >/dev/null; "$bin" new -n here -- /bin/sh -c 'sleep 900' >/dev/null || exit 1
known() { [ -s "$dir/known" ] && echo yes || echo no; }

play 60@key:f7 1000@key:enter; sleep 5
is "a new computer is not trusted by Return" "no 0" "$(known) $(logins)"; shut
play 60@key:f7 1000@click:730,444; sleep 5
is "nor when the user says no" "no 0" "$(known) $(logins)"; shut
play 60@key:f7 1000@click:601,444 2000@type:open_sesame 2400@key:enter
is "trusted by a click, and with the passphrase, it is reached" 1 "$(until_at 1 60)"
is "and it is known from now on" yes "$(known)"
is "a command needs no passphrase meanwhile" "there" "$("$bin" --host far ls 2>&1 </dev/null | sed -n 's/^s[0-9]* *//p')"
is "as it uses the same login" 1 "$(logins)"; shut
play 60@key:f7; is "nor does a window that is opened soon after" "1 1" "$(until_at 1) $(logins)"; shut; settle

play 60@key:f7 1000@type:wrong 1400@key:enter 2400@type:open_sesame 2800@key:enter
is "after a wrong one it asks again" "1 2" "$(until_at 1 60) $(logins)"; shut; settle

play 60@key:f7; sleep 3; shut; sleep 2
is "a window that ends takes a waiting ssh along" 0 "$(pgrep -f "UserKnownHostsFile=$dir/known" | wc -l | tr -d ' ')"
: > "$dir/calls"; play 60@key:f7 1000@click:657,444; sleep 6
is "after Cancel it is not tried again" 1 "$(wc -l < "$dir/calls" | tr -d ' ')"
is "and ssh is gone" 0 "$(pgrep -f "UserKnownHostsFile=$dir/known" | wc -l | tr -d ' ')"
is "with no try at logging in" 0 "$(grep -c 'Failed' "$dir/log")"; shut

echo 'connect-hosts = on' >> "$dir/config"; : > "$dir/calls"; play 3500@key:f7 4500@type:open_sesame 4900@key:enter; sleep 3
is "one that does not show asks for nothing" "1 0 0" "$(grep -c BatchMode=yes "$dir/calls") $(grep -vc BatchMode=yes "$dir/calls") $(at)"
is "and does once the user turns to it" "1 1" "$(until_at 1 60) $(grep -vc BatchMode=yes "$dir/calls")"; shut; settle

sed -i.old "s|^host far = |host far = me@nowhere.invalid,|; s|^connect-hosts.*|share-ssh = off|" "$dir/config"; : > "$dir/calls"
play 60@key:f7 2000@type:open_sesame 2400@key:enter
is "the second of two addresses is tried when the first leads nowhere" "1 2" "$(until_at 1 60) $(wc -l < "$dir/calls" | tr -d ' ')"
is "no login is kept if none is to be shared" 0 "$(ls "$dir" | grep -c '^ssh-')"; shut
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$3'"; failed=1;; esac; }
has "a command says which address it speaks of" "$me: " "$("$bin" hosts check far 2>&1 </dev/null)"
is "of the ways to ask at most the last is left" 1 "$([ "$(ls "$dir" | grep -cE '^near[.][A-Za-z0-9_-]{8}$')" -le 1 ] && echo 1)"
[ $failed = 0 ] || exit 1
echo "all well"
