#!/bin/sh
# What an administrator fixes for all users of a computer. It writes /etc/rexcee, so it is for a Linux container, as root:
#   cli/tests/fixed.sh
if [ "$(uname)" != Linux ] || [ "$(id -u)" != 0 ] || [ -e /etc/rexcee ] || ! command -v setpriv >/dev/null; then
    echo "skipped: it is for root in a Linux container"; exit 0
fi
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee
dir=$(mktemp -d /tmp/rx.XXXX); chmod 755 "$dir"; mkdir "$dir/home"; chown 1000:1000 "$dir/home"
failed=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
# As a user of the computer.
rx() { setpriv --reuid 1000 --regid 1000 --clear-groups env HOME="$dir/home" REXCEE_SOCKET="$dir/home/s" REXCEE_CONFIG="$dir/home/c" "$bin" "$@" 2>&1; }
code() { "$@" >/dev/null 2>&1; echo $?; }
says() { rx "$@" | grep -c "$what"; }
trap 'rx server stop --forget >/dev/null; rm -rf "$dir" /etc/rexcee' EXIT
printf 'shell = /bin/sh\nclipboard-write = on\nhost there = me@nowhere.invalid\n' > "$dir/home/c"; chown 1000:1000 "$dir/home/c"
ssh-keygen -q -t ed25519 -N '' -f "$dir/key" && chmod 644 "$dir/key" "$dir/key.pub"

what='nothing is fixed'; is "without rules nothing is fixed" 1 "$(says config fixed)"
is "and the hosts are the user's" 1 "$(rx hosts | grep -c there)"

mkdir -m 755 /etc/rexcee
printf 'managed-by = Example Corp\nclipboard-write = off\nremote = off\n' > /etc/rexcee/fixed; chmod 644 /etc/rexcee/fixed
is "rules are told" "0 1 1 1" "$(code rx config fixed) $(rx config fixed | grep -c '^fixed by Example Corp, in /etc/rexcee/fixed') $(rx config fixed | grep -c '^clipboard-write = off') $(rx config fixed | grep -c '^other computers: off')"
is "as JSON too" '"off"' "$(rx config fixed --json | tr -d ' \n' | grep -o '"clipboard-write":"off"' | cut -d: -f2)"
what='turned off by Example Corp'
is "a host of the file is not reached" 1 "$(says ls --host there)"
is "nor one by its address" 1 "$(says ls --host me@nowhere.invalid)"
is "nor by a copy" 1 "$(says cp /etc/hostname me@nowhere.invalid:)"
is "nor is one added" 1 "$(says hosts add other me@nowhere.invalid)"
is "nor reaches one in" 1 "$(rx pipe </dev/null | grep -c "$what")"
is "nor is a device paired" 1 "$(says pair add phone "$dir/key.pub" --yes)"
is "this computer's own sessions work" 0 "$(code rx new -n mine)"
is "a diagnosis tells of it, but not whose it is" "1 0" "$(rx diagnose | grep -c 'Other computers are turned off') $(rx diagnose | grep -c Example)"

printf 'pairing = off\n' > /etc/rexcee/fixed
is "with pairing alone off, hosts stay" 1 "$(rx hosts | grep -c there)"
is "no device is paired" 1 "$(rx pair add phone "$dir/key.pub" --yes | grep -c 'pairing was turned off')"
paired() { SSH_ORIGINAL_COMMAND='rexcee pipe' rx pipe </dev/null; }
is "one that was paired before gets nothing" 1 "$(paired | grep -c 'pairing was turned off')"
is "who may log in does" 0 "$(rx pipe </dev/null | grep -c 'turned off')"

printf 'clipboard-write = off\n' > /etc/rexcee/fixed; chmod 666 /etc/rexcee/fixed
is "a file that others may write is not trusted" "1 1" "$(code rx config fixed) $(rx config fixed | grep -c 'nobody else may write')"
is "and all is off" 1 "$(rx ls --host there | grep -c 'other computers were turned off')"
chmod 644 /etc/rexcee/fixed; chown 1000 /etc/rexcee/fixed
is "nor one that is a user's" 1 "$(code rx config fixed)"
chown 0 /etc/rexcee/fixed; chmod 777 /etc/rexcee
is "nor one in a folder that others may write" 1 "$(code rx config fixed)"
chmod 700 /etc/rexcee
is "nor one that cannot be looked at" 1 "$(code rx config fixed)"
chmod 755 /etc/rexcee; echo 'clipboard-write = perhaps' > /etc/rexcee/fixed
is "a wrong value turns all off" "1 1" "$(code rx config fixed) $(rx ls --host there | grep -c 'other computers were turned off')"
echo 'later-thing = 1' > /etc/rexcee/fixed
is "an unknown name does not" "1 0" "$(rx config fixed | grep -c later-thing) $(rx ls --host there | grep -c 'turned off')"
exit $failed
