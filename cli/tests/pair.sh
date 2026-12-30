#!/bin/sh
# Pairing with a real sshd, which this user runs on this computer alone, with keys and a home folder of its own:
#   cli/tests/pair.sh, after `ceesafec build` in cli. It needs OpenSSH's server and client.
here=$(cd "$(dirname "$0")/.." && pwd); bin=$here/out/rexcee
dir=$(mktemp -d /tmp/rexcee-pair.XXXXXX); port=${PORT:-24917}
export HOME=$dir/home REXCEE_CONFIG=$dir/config REXCEE_SOCKET=$dir/near SHELL=/bin/sh
unset REXCEE_BLOCK SSH_AUTH_SOCK
mkdir -p "$HOME"; failed=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$3'"; failed=1;; esac; }
for k in host full look; do ssh-keygen -q -t ed25519 -N '' -C "$k" -f "$dir/$k"; done
cat > "$dir/sshd" <<END
ListenAddress 127.0.0.1
Port $port
HostKey $dir/host
PidFile none
AuthorizedKeysFile $HOME/.ssh/authorized_keys
StrictModes no
UsePAM no
PasswordAuthentication no
KbdInteractiveAuthentication no
SetEnv HOME=$HOME REXCEE_SOCKET=$dir/far REXCEE_CONFIG=$dir/farconfig
END
# The devices are two at one address, so each logs in by itself. Not so the last part.
echo 'share-ssh = off' > "$dir/config"; echo 'shell = /bin/sh' > "$dir/farconfig"
"$(command -v sshd || echo /usr/sbin/sshd)" -D -e -f "$dir/sshd" 2> "$dir/log" & daemon=$!
trap 'REXCEE_SOCKET=$dir/far "$bin" server stop >/dev/null 2>&1; kill $daemon 2>/dev/null; rm -rf "$dir"' EXIT
sleep 0.5
echo "[127.0.0.1]:$port $(cut -d' ' -f1,2 "$dir/host.pub")" > "$dir/known"
# An ssh for each device, with its key and no others.
for k in full look; do
    printf '#!/bin/sh\nexec ssh -F none -i %s -o IdentitiesOnly=yes -o UserKnownHostsFile=%s -p %s "$@"\n' "$dir/$k" "$dir/known" "$port" > "$dir/ssh-$k"
    chmod +x "$dir/ssh-$k"
done
me=$(id -un)@127.0.0.1
full() { REXCEE_SSH=$dir/ssh-full "$bin" -H "$me" "$@"; }
look() { REXCEE_SSH=$dir/ssh-look "$bin" -H "$me" "$@"; }

full ls >/dev/null 2>&1; is "a device that is not paired stays out" 1 $?
echo n | "$bin" pair add full "$dir/full.pub" >/dev/null; is "without a yes nothing happens" 1 $?
is "nor is a file made" no "$([ -e "$HOME/.ssh/authorized_keys" ] && echo yes || echo no)"
has "the key's number is shown" "$(ssh-keygen -l -f "$dir/full.pub" | cut -d' ' -f2)" "$(echo n | "$bin" pair add full "$dir/full.pub")"
"$bin" pair add full "$dir/full" --yes >/dev/null 2>&1; is "a private key is refused" 1 $?
echo y | "$bin" pair add full "$dir/full.pub" >/dev/null; is "a device is paired" 0 $?
"$bin" pair add look - --watch --yes < "$dir/look.pub" >/dev/null; is "and one that may only watch" 0 $?
is "both are listed" "full all look watches" "$("$bin" pair list | awk '{printf "%s%s %s", s, $1, $2; s=" "}')"
is "the file is the user's alone" 600 "$(stat -c %a "$HOME/.ssh/authorized_keys" 2>/dev/null || stat -f %Lp "$HOME/.ssh/authorized_keys")"
"$bin" pair add again "$dir/full.pub" --yes >/dev/null 2>&1; is "a key is paired once" 1 $?

full new -n there >/dev/null; is "the first makes a session" 0 $?
full send --enter 'echo $((40+2))-typed' >/dev/null; sleep 0.7
has "and types" "42-typed" "$(full capture --trim)"
has "but gets nothing other than RexCee" "RexCee pipe" "$("$dir/ssh-full" -T "$me" 'echo broken-out' < /dev/null)"
"$dir/ssh-full" -N -o ExitOnForwardFailure=yes -R 24918:127.0.0.1:22 "$me" 2>/dev/null & tunnel=$!; sleep 1.5
is "nor a port" no "$(kill $tunnel 2>/dev/null && echo yes || echo no)"

has "the other sees the session" there "$(look ls)"
has "and what is in it" "42-typed" "$(look capture -b 1 --trim)"
has "it does not type" "only watch" "$(look send -b 1 --enter 'echo no' 2>&1)"
allowed="state.get state.watch block.show block.hide block.capture client.show block.size client.limit"
wrong=
for method in $(sed -n 's/^| \([a-z.]*\.[a-z., ]*\) |.*/\1/p' "$here/../docs/PROTOCOL.md" | tr -d ,); do
    case " $allowed " in *" $method "*) continue;; esac
    said=$(look api "$method" '{"block":1,"session":2,"window":3,"name":"x","text":"x"}' 2>&1)
    case "$said" in *"only watch"*) tried=$((tried + 1));; *) wrong="$wrong $method";; esac
done
is "all but looking is refused" "" "$wrong"
is "for each method there is" yes "$([ "${tried:-0}" -gt 25 ] && echo yes || echo "only $tried")"
is "its session is as it was" 1 "$(full ls | grep -c there)"

: > "$dir/config"; full ls >/dev/null; is "its login stays for a while" 1 "$(ls "$dir" | grep -c '^ssh-[0-9a-f]\{16\}$')"
"$bin" pair remove full >/dev/null; full ls >/dev/null 2>&1; is "one that is removed stays out, with its login too" 1 $?
for s in "$dir"/ssh-????????????????; do ssh -F none -o ControlPath="$s" -O exit x 2>/dev/null; done; echo 'share-ssh = off' > "$dir/config"
full ls >/dev/null 2>&1; is "and without" 1 $?
look ls >/dev/null; is "the other does not" 0 $?
"$bin" pair remove full >/dev/null 2>&1; is "nobody is removed twice" 1 $?
exit $failed
