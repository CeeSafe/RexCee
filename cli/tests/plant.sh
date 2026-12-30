#!/bin/sh
# RexCee put on another computer over ssh, and what is said of one that cannot be reached: cli/tests/plant.sh, after `ceesafec build`
# in cli. The other computer is an sshd of this user with a home folder of its own. On Linux; it needs OpenSSH, and no network.
[ "$(uname -s)" = Linux ] || { echo "ok   (on Linux only)"; exit 0; }
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee
dir=$(mktemp -d /tmp/rexcee-plant.XXXXXX) || exit 1
port=${PORT:-24947}; failed=0; daemon=
export HOME=$dir/home REXCEE_CONFIG=$dir/config REXCEE_SOCKET=$dir/near SHELL=/bin/sh REXCEE_SSH=$dir/ssh
unset REXCEE_BLOCK SSH_AUTH_SOCK REXCEE_VERSION REXCEE_INSTALL
mkdir -p "$HOME/.ssh" "$dir/far home" "$dir/tools" "$dir/release"
far=$dir/far\ home
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$3'"; failed=1;; esac; }
finish() {
    HOME=$far REXCEE_SOCKET=$dir/far "$bin" server stop --forget >/dev/null 2>&1
    [ -z "$daemon" ] || kill "$daemon"; sleep 0.3; rm -rf "$dir"
}
trap finish EXIT
for k in host key; do ssh-keygen -q -t ed25519 -N '' -C "$k" -f "$dir/$k"; done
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
SetEnv "HOME=$far" PATH=$dir/tools:/usr/bin:/bin REXCEE_SOCKET=$dir/far REXCEE_CONFIG=$dir/farconfig
END
/usr/sbin/sshd -D -e -f "$dir/sshd" 2> "$dir/log" & daemon=$!
sleep 0.5
echo "[127.0.0.1]:$port $(cut -d' ' -f1,2 "$dir/host.pub")" > "$dir/known"
printf '#!/bin/sh\nexec ssh -F none -i %s -o IdentitiesOnly=yes -o UserKnownHostsFile=${KNOWN:-%s} -p ${AT:-%s} "$@"\n' "$dir/key" "$dir/known" "$port" > "$dir/ssh"
chmod +x "$dir/ssh"; me=$(id -un)@127.0.0.1
# What is put there goes into the home folder there.
[ "$("$dir/ssh" "$me" 'cd; pwd')" = "$far" ] || { echo "FAIL the other computer has no home of its own"; exit 1; }

# A release of this very program, and a curl that only copies.
case "$(uname -m)" in x86_64) arch=x64;; *) arch=arm64;; esac
name=RexCee-9.9.9-linux-$arch; mkdir "$dir/release/$name"
cp "$bin" "$dir/release/$name/rexcee"; echo app > "$dir/release/$name/rexcee_app"; echo text > "$dir/release/$name/LICENSES.txt"
(cd "$dir/release" && tar -czf "$name.tar.gz" "$name" && sha256sum "$name.tar.gz" > SHA256SUMS)
printf '#!/bin/sh\nexec cp "${2#file://}" "$4"\n' > "$dir/tools/curl"; chmod +x "$dir/tools/curl"
export REXCEE_DOWNLOAD_BASE=file://$dir/release
echo 'shell = /bin/sh' | tee "$dir/config" > "$dir/farconfig"

"$bin" hosts add there "$me"
out=$("$bin" hosts check there); has "it is told that RexCee is not there" "there  no rexcee" "$out"
has "and what puts it there" "rexcee hosts install there" "$out"
out=$("$bin" -H there ls 2>&1); has "so does a command" "rexcee hosts install there" "$out"
out=$("$bin" hosts install there 2>&1); is "it is put there" 0 $?
has "its script is heard" "RexCee 9.9.9 is in" "$out"; has "and what to do next" "there has RexCee now" "$out"
is "it is in that home" yes "$([ -x "$far/.local/bin/rexcee" ] && echo yes)"
has "where it is, is kept" "'$far/.local/bin/rexcee'" "$("$bin" hosts)"
has "it answers" "there  reachable" "$("$bin" hosts check there)"
"$bin" -H there new -n made >/dev/null; has "and runs" made "$("$bin" -H there ls)"
"$bin" hosts install there >/dev/null 2>&1; is "again is an update" "0 1" "$? $("$bin" hosts | grep -c '^there ')"
"$bin" hosts install new "$me" >/dev/null 2>&1; has "a new one is added" "new  reachable" "$("$bin" hosts check new)"
out=$("$bin" hosts install "$me" 2>&1); has "one without a name is told about" "hosts add NAME $me" "$out"
"$bin" hosts install there "$me" >/dev/null 2>&1; is "an address for one that is known is an error" 1 $?
echo wrong > "$dir/release/$name.tar.gz"
out=$("$bin" hosts install there 2>&1); is "what its checksum denies is not installed" 1 $?
has "and is told" "nothing was installed" "$out"
REXCEE_DOWNLOAD_BASE="file://x';id;'" "$bin" hosts install there >/dev/null 2>&1; is "no quote is handed on" 1 $?

out=$(AT=1 "$bin" hosts check there); has "a computer without ssh" "no ssh server runs there" "$out"
out=$(KNOWN=/dev/null "$bin" hosts check there); has "a stranger" "does not know this computer yet" "$out"
echo 'share-ssh = off' >> "$dir/config"; : > "$dir/authorized"; out=$("$bin" hosts check there); has "a key that is not taken" "ssh-copy-id $me" "$out"
has "the advice is in JSON too" '"advice":"It takes none' "$("$bin" hosts check there --json)"
out=$("$bin" hosts install there 2>&1); has "an install that cannot begin says the same" "ssh-copy-id $me" "$out"
"$bin" hosts add nowhere me@no-such-computer.invalid
has "a name that is none" "No computer has that name" "$("$bin" hosts check nowhere)"

# With the computer: programs in the place of systemd's write down what they are asked.
for t in systemctl loginctl; do printf '#!/bin/sh\necho "%s $*" >> %s/asked\n' $t "$dir" > "$dir/tools/$t"; chmod +x "$dir/tools/$t"; done
out=$(PATH=$dir/tools:$PATH "$bin" server install --at-boot); is "the server can start with the computer" 0 $?
has "systemd's part of it" "loginctl enable-linger" "$(cat "$dir/asked")"
is "beside the start at login" yes "$([ -s "$HOME/.config/systemd/user/rexcee.service" ] && echo yes)"
printf '#!/bin/sh\necho "no right" >&2; exit 1\n' > "$dir/tools/loginctl"
out=$(PATH=$dir/tools:$PATH "$bin" server install --at-boot 2>&1); is "without the right to it that is told" 1 $?
has "with what may help" "sudo loginctl enable-linger" "$out"
exit $failed
