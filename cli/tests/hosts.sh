#!/bin/sh
# Ports, sockets and the ssh agent between two computers, with a real sshd that this user runs on this computer alone, with keys and a
# home folder of its own: cli/tests/hosts.sh, after `ceesafec build` in cli. It needs OpenSSH and nc.
# Only processes that it started are stopped, each by its number.
here=$(cd "$(dirname "$0")/.." && pwd); bin=$here/out/rexcee
dir=$(mktemp -d /tmp/rexcee-hosts.XXXXXX) || exit 1
port=${PORT:-24927}; failed=0; daemon=; agent=; listeners=
export HOME=$dir/home REXCEE_CONFIG=$dir/config REXCEE_SOCKET=$dir/near SHELL=/bin/sh REXCEE_SSH=$dir/ssh
unset REXCEE_BLOCK SSH_AUTH_SOCK SSH_AGENT_PID
mkdir -p "$HOME/.ssh"
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
far() { REXCEE_SOCKET=$dir/far "$bin" "$@"; }
finish() {
    "$bin" server stop --forget >/dev/null 2>&1; far server stop --forget >/dev/null 2>&1
    for p in $listeners $agent $daemon; do kill "$p" 2>/dev/null; done
    sleep 0.3; rm -rf "$dir"
}
trap finish EXIT
for k in host key lent; do ssh-keygen -q -t ed25519 -N '' -C "$k" -f "$dir/$k"; done
cp "$dir/key.pub" "$HOME/.ssh/authorized_keys"
cat > "$dir/sshd" <<END
ListenAddress 127.0.0.1
Port $port
HostKey $dir/host
PidFile none
AuthorizedKeysFile $HOME/.ssh/authorized_keys
StrictModes no
UsePAM no
PasswordAuthentication no
SetEnv REXCEE_SOCKET=$dir/far REXCEE_CONFIG=$dir/farconfig
END
"$(command -v sshd || echo /usr/sbin/sshd)" -D -e -f "$dir/sshd" 2> "$dir/log" & daemon=$!
sleep 0.5
echo "[127.0.0.1]:$port $(cut -d' ' -f1,2 "$dir/host.pub")" > "$dir/known"
# ssh in its place has the script's number, which is written down.
printf '#!/bin/sh\necho $$ > %s\nexec ssh -F none -i %s -o IdentitiesOnly=yes -o UserKnownHostsFile=%s -p %s "$@"\n' "$dir/last" "$dir/key" "$dir/known" "$port" > "$dir/ssh"
chmod +x "$dir/ssh"
me=$(id -un)@127.0.0.1
printf 'shell = /bin/sh\nhost there = %s %s\n' "$me" "$bin" > "$dir/config"; echo 'shell = /bin/sh' > "$dir/farconfig"

# What answers once at a port or a socket, and what asks there. Where a try fails nothing listens yet.
answers() { echo "$1" > "$dir/say"; nc -l "$2" "$3" < "$dir/say" >/dev/null & listeners="$listeners $!"; }
asks() { i=0; got=; while [ -z "$got" ] && [ $i -lt 25 ]; do got=$(nc -w 2 "$@" < /dev/null 2>/dev/null); i=$((i + 1)); sleep 0.2; done; echo "$got"; }
"$bin" new -n near >/dev/null
is "a wrong port is refused at once" 1 "$("$bin" forward there 0 >/dev/null 2>&1; echo $?)"
answers over-there 127.0.0.1 24931; one=$("$bin" forward there 24930:24931)
is "a port of there is here" over-there "$(asks 127.0.0.1 24930)"
answers by-socket -U "$dir/theirs"; "$bin" forward there "$dir/ours:$dir/theirs" >/dev/null
is "a Unix socket too" by-socket "$(asks -U "$dir/ours")"
is "which is the user's alone" 600 "$(stat -c %a "$dir/ours" 2>/dev/null || stat -f %Lp "$dir/ours")"
answers over-here 127.0.0.1 24933; two=$("$bin" forward --back there 24932:24933)
is "and a port of here is there" over-here "$(asks 127.0.0.1 24932)"
is "all are listed" "$one 24930:24931 from there;$two 24932:24933 to there;" "$("$bin" forwards | grep ':2493' | sed 's/  */ /g' | tr '\n' ';')"
"$bin" close "$one"; sleep 0.7; is "one that is closed listens no longer" "" "$(nc -w 1 127.0.0.1 24930 < /dev/null 2>/dev/null)"
# For as long as a command runs, with the address it has here. A port that is taken here gives way to another.
answers taken-here 127.0.0.1 24936; sleep 0.3
"$bin" forward --open --print there http://localhost:24936/app > "$dir/opened" 2>/dev/null & opening=$!; listeners="$listeners $opening"
i=0; while [ $i -lt 40 ] && ! grep -q '^http' "$dir/opened"; do i=$((i + 1)); sleep 0.2; done
url=$(grep '^http' "$dir/opened"); is "a page there has an address here" "http://localhost:/app" "$(echo "$url" | sed 's/:[0-9][0-9]*\//:\//')"
is "with a port that was free" 0 "$(echo "$url" | grep -c 24936)"
kill "$(cat "$dir/last")" 2>/dev/null; wait "$opening" 2>/dev/null
"$bin" forward --open --back there 3000 >/dev/null 2>&1; is "what is here needs no opening" 1 $?
is "a computer that answers is told, with sshd too" "there  reachable" "$("$bin" hosts check there | sed 's/  version.*//')"
echo taken > "$dir/file"; is "a file in the way stays" "1 taken" "$("$bin" forward --here there "$dir/file:$dir/theirs" >/dev/null 2>&1; echo "$? $(cat "$dir/file")")"
"$bin" server stop >/dev/null; sleep 0.7
is "a server that comes back brings no forwards" "" "$("$bin" forwards)"

# A connection that drops, with a stand-in for ssh: it holds the first time, then ends as ssh does.
cat > "$dir/drops" <<END
#!/bin/sh
echo try >> $dir/tries; [ \$(wc -l < $dir/tries) -eq 1 ] && sleep 10.5
[ \$(wc -l < $dir/tries) -ge 3 ] && exit 7
exit 255
END
chmod +x "$dir/drops"; REXCEE_SSH=$dir/drops "$bin" forward --here there 24940 >/dev/null 2>&1; ended=$?
is "one that drops is tried again, until ssh ends otherwise" "3 7" "$(wc -l < "$dir/tries" | tr -d ' ') $ended"
printf '#!/bin/sh\necho try >> %s\nexit 255\n' "$dir/never" > "$dir/drops"; REXCEE_SSH=$dir/drops "$bin" forward --here there 24940 >/dev/null 2>&1
is "one that never held is not" 1 "$(wc -l < "$dir/never" | tr -d ' ')"

# The agent: while the connection holds, blocks that start there have its keys.
eval "$(ssh-agent -a "$dir/agent" -s)" >/dev/null; agent=$SSH_AGENT_PID; ssh-add -q "$dir/lent" 2>/dev/null
# The other computer has none of its own.
unset SSH_AUTH_SOCK
far new -n far >/dev/null
far run --keep-open --wait -n a -- sh -c 'echo ${SSH_AUTH_SOCK:-none}' >/dev/null; is "without it there is none" 1 "$(far capture -w a | grep -c "^none")"
(sleep 5) | SSH_AUTH_SOCK=$dir/agent "$dir/ssh" -T -A "$me" "$bin pipe --agent" >/dev/null 2>&1 & sleep 1.5
far run --keep-open --wait -n b -- sh -c 'ssh-add -l' >/dev/null; is "with it its keys are there" 1 "$(far capture -w b | grep -c lent)"
sleep 5; far run --keep-open --wait -n c -- sh -c "SSH_AUTH_SOCK=$dir/far.agent ssh-add -l" >/dev/null 2>&1
is "and gone with the connection" 0 "$(far capture -w c | grep -c ED25519)"
exit $failed
