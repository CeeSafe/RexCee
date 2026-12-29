#!/bin/sh
# Blocks of another computer in a window of this one: cli/tests/away.sh [REXCEE], after `ceesafec build` in cli. The other computer is a
# second server here, with a script in place of ssh.
bin=${1:-$(cd "$(dirname "$0")/.." && pwd)/out/rexcee}
dir=$(mktemp -d /tmp/rexcee-away.XXXXXX); failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config REXCEE_SSH=$dir/ssh SHELL=/bin/sh
unset REXCEE_BLOCK
far() { REXCEE_SOCKET=$dir/far "$bin" "$@"; }
trap '"$bin" server stop --forget >/dev/null 2>&1; far server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
# until WHAT PART COMMAND…: what the command prints comes to have that part.
until_has() {
    what=$1; part=$2; shift 2; i=0
    while [ $i -lt 100 ]; do case "$("$@" 2>&1)" in *"$part"*) echo "ok   $what"; return;; esac; sleep 0.1; i=$((i + 1)); done
    echo "FAIL $what: no '$part' in '$("$@" 2>&1)'"; failed=1
}
count() { far ls | grep -c " b[0-9]"; }
gone() { if [ -e "$dir/$1" ]; then echo there; else echo gone; fi; }
# Each connection leaves its number, by which it can be cut; with the file `cut` there is no way at all.
cat > "$dir/ssh" <<END
#!/bin/sh
if [ -e $dir/cut ]; then echo "ssh: no route" >&2; exit 255; fi
exec 3<&0; REXCEE_SOCKET=$dir/far "$bin" pipe <&3 & echo \$! >> $dir/links
wait \$!; status=\$?; [ \$status -gt 128 ] && { echo "ssh: it broke" >&2; exit 255; }; exit \$status
END
chmod +x "$dir/ssh"; printf 'shell = /bin/sh\nhost far = me@far\n' > "$dir/config"

"$bin" new -n here >/dev/null
b=$("$bin" split --on far); far_has() { far capture -b "$1" --trim; }
"$bin" send -b "$b" --enter 'echo $((6*7)) on $REXCEE_SOCKET'
until_has "a shell there is in a block here" "42 on $dir/far" "$bin" capture -b "$b" --trim
until_has "which tells where it is" "far:" "$bin" ls
is "there it is in no window" "in the background" "$(far ls | head -1)"
"$bin" send -b "$b" --enter 'stty size'
until_has "it has the size of the block here" "$("$bin" api block.status "{\"block\":${b#b}}" | sed 's/.*"columns":\([0-9]*\),"rows":\([0-9]*\).*/\2 \1/')" "$bin" capture -b "$b" --trim
"$bin" send -b "$b" --enter 'printf "\033[c"; od -An -c -N7; echo; echo asked'; "$bin" send-key -b "$b" enter; sleep 1
is "what a program asks its terminal is answered once" 1 "$("$bin" capture -b "$b" --trim | grep -c '033   \[   ?')"
"$bin" send-key -b "$b" ctrl+c; "$bin" send -b "$b" --enter 'clear; keeps=yes'
"$bin" run --on far --wait -- sh -c 'exit 7' >/dev/null; is "its status comes here" 7 $?
"$bin" run --on far --wait -- sh -c 'kill -9 $$' >/dev/null; is "and a signal" 137 $?
SECRET_THING=1 "$bin" run --on far --keep-open --label env --env SAID="it's 1" -- sh -c 'echo "[$SAID] $1"' x 'two  words' >/dev/null
until_has "words and variables arrive as they are" "[it's 1] two  words" "$bin" capture -b env --trim
"$bin" close env
"$bin" run --on nowhere >/dev/null 2>&1; is "a computer that is not known is an error" 1 $?
is "nothing else is left there" 1 "$(count)"

# The connection breaks, and comes back.
touch "$dir/cut"; kill "$(head -1 "$dir/links")"
until_has "that it broke is told" "Trying again" "$bin" capture -b "$b" --trim
far send -b "$(far ls | grep -o 'b[0-9][0-9]*' | head -1)" --enter 'echo meanwhile'
rm "$dir/cut"
until_has "it connects again, and shows what came meanwhile" meanwhile "$bin" capture -b "$b" --trim
"$bin" send -b "$b" --enter 'echo keeps=$keeps'; until_has "in the same shell" "keeps=yes" "$bin" capture -b "$b" --trim

# This server ends, and the program there does not.
"$bin" server restart >/dev/null
"$bin" send -b "$b" --enter 'echo still=$keeps'; until_has "after a restart of this server too" "still=yes" "$bin" capture -b "$b" --trim
is "there is one still" 1 "$(count)"
"$bin" send -b "$b" --enter exit; sleep 1.5
is "its end closes the block" 0 "$("$bin" ls | grep -c "$b ")"
is "and nothing is left there" 0 "$(count)"

# A block that is closed takes its program along.
b=$("$bin" split --on far -- sh -c "touch $dir/runs; trap 'rm $dir/runs; exit' HUP; while :; do sleep 0.2; done")
until_has "another one runs" there gone runs
"$bin" close "$b"; until_has "closed here it ends there" gone gone runs
is "with its block" 0 "$(count)"
b=$("$bin" split --on far); until_has "one more" "b" far ls; far server stop --forget >/dev/null
until_has "that the server there was stopped is told" "Enter tries again" "$bin" capture -b "$b" --trim
"$bin" send-key -b "$b" enter; until_has "and that its program is gone" "has ended" "$bin" capture -b "$b" --trim
"$bin" send-key -b "$b" enter; sleep 0.7; is "after which it closes" 0 "$("$bin" ls | grep -c "$b ")"
exit $failed
