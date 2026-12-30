#!/bin/sh
# The list of files and the viewer, in blocks of a server of their own:
#   cli/tests/files.sh [PROGRAM]       after `ceesafec build` in cli
bin=${1:-$(cd "$(dirname "$0")/.." && pwd)/out/rexcee}
dir=$(mktemp -d /tmp/rexcee-files.XXXXXX); dir=$(cd "$dir" && pwd -P); failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config HOME=$dir PATH="$(dirname "$bin"):$PATH"
unset REXCEE_BLOCK
trap '"$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
printf 'shell = /bin/sh\n' > "$dir/config"
mkdir -p "$dir/things/deep"
printf 'hello there\n' > "$dir/things/a.txt"; printf 'n;m\nx;1\n' > "$dir/things/b.csv"; printf '{"k":[true]}' > "$dir/things/c.json"
(cd "$dir/things" && tar czf d.tgz a.txt b.csv)
# has WHAT BLOCK TEXT: the block shows the text within five seconds.
has() {
    i=0
    while [ $i -lt 50 ]; do
        "$bin" capture -b "$2" 2>/dev/null | grep -qF -- "$3" && { echo "ok   $1"; return; }
        sleep 0.1; i=$((i + 1))
    done
    echo "FAIL $1: no '$3' in"; "$bin" capture -b "$2" | grep . | head -8; failed=1
}
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
keys() { "$bin" send-key -b "$list" "$@" >/dev/null; }
# made WORDS…: the number of the block that this makes.
made() { "$bin" "$@" --json | sed 's/.*"block":\([0-9]*\).*/b\1/'; }
blocks() { "$bin" api state.get | tr '{' '\n' | grep -c '"folder"'; }

list=$("$bin" new -n files -- "$bin" files "$dir/things")
has "the list" "$list" "deep/"
has "a file's size" "$list" "12 B"
keys down enter
sleep 1
view=$("$bin" ls --json | tr -c '0-9a-z":' '\n' | sed -n 's/^"id":\([0-9]*\)$/\1/p' | sort -n | tail -1)
is "one block is beside it" 2 "$(blocks)"
has "that shows the file" "$view" "hello there"
keys down enter
has "the same shows the next one, as a table" "$view" "1 row"
keys down enter
has "and JSON" "$view" '"k": ['
keys down enter
has "and what is in an archive" "$view" "b.csv"
is "still in that block" 2 "$(blocks)"
"$bin" send -b "$view" q >/dev/null; sleep 0.7
is "q ends it" 1 "$(blocks)"
keys home enter
has "a folder" "$list" "nothing here"
: > "$dir/things/deep/new.txt"
has "what another program puts there" "$list" "new.txt"
"$bin" send -b "$list" "rnewer.txt" >/dev/null
has "a name is written" "$list" "New name: new.txtnewer.txt"
"$bin" send -b "$list" "$(printf '\025')newer.txt" --enter >/dev/null
has "and given" "$list" " newer.txt"
is "to the file" newer.txt "$(ls "$dir/things/deep")"
if command -v python3 >/dev/null; then
    # A window that comes later gets everything, though the size is the same.
    is "all is written again when it is asked for" 2 "$(python3 - "$bin" "$dir/things" <<'END'
import fcntl, os, pty, select, struct, sys, termios, time
pid, fd = pty.fork()
if pid == 0:
    os.environ.pop("REXCEE_BLOCK", None); os.execv(sys.argv[1], ["rexcee", "files", sys.argv[2]])
def size(rows): fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", rows, 60, 0, 0))
def heard(seconds):
    out, end = b"", time.time() + seconds
    while time.time() < end:
        if select.select([fd], [], [], 0.05)[0]: out += os.read(fd, 65536)
    return out
size(10); first = heard(1.5); size(11); size(10); again = heard(1)
print((b"a.txt" in first) + (b"a.txt" in again)); os.write(fd, b"q")
END
)"
fi
"$bin" server restart >/dev/null 2>&1; sleep 1.5
has "after a restart the command is there again" "$list" "files $dir/things/deep"
# Its keys are the user's, and what it does others can have it do by name.
printf 'shell = /bin/sh\nfiles-key x = above\nfiles-key j = none\nview-key e = quit\nopen .md = %s/shows {}\nopen .json = system\n' "$dir" > "$dir/config"
printf '#!/bin/sh\ncat -n "$1"; sleep 60\n' > "$dir/shows"; chmod +x "$dir/shows"
"$bin" config reload >/dev/null 2>&1; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.5
printf 'some words\n' > "$dir/things/e.md"
list=$("$bin" new -n again --json -- "$bin" files "$dir/things/deep" | sed 's/.*"block":\([0-9]*\).*/b\1/')
has "the list" "$list" "newer.txt"
"$bin" send -b "$list" x >/dev/null; has "a key of the user's own" "$list" "b.csv"
"$bin" send -b "$list" '?' >/dev/null; has "is in the list of keys" "$list" "Left, Backspace, h"
has "with the others" "$list" "x, Left"
"$bin" send -b "$list" '?' >/dev/null; sleep 0.5
is "where it is can be asked" "$dir/things" "$("$bin" act -b "$list" | head -1)"
is "and what it does" 1 "$("$bin" act -b "$list" | grep -c '^rename$')"
"$bin" act -b "$list" choose b.csv; "$bin" act -b "$list" rename "it's b.csv"; has "it renames by name" "$list" "it's b.csv"
is "the file" 1 "$(ls "$dir/things" | grep -c "^it's b.csv")"
"$bin" act -b "$list" filter .md; has "it filters" "$list" "only with"
"$bin" act -b "$list" open; sleep 1
is "a kind with a program of its own opens beside" 2 "$(blocks)"
view=$("$bin" ls --json | tr -c '0-9a-z":' '\n' | sed -n 's/^"id":\([0-9]*\)$/\1/p' | sort -n | tail -1)
has "with that program" "$view" "1  some words"
"$bin" close "$view" >/dev/null 2>&1
is "what it cannot do is an error" 1 "$("$bin" act -b "$list" fly >/dev/null 2>&1; echo $?)"
is "what tries to look like it is none" 0 "$("$bin" send -b "$list" "$(printf '\033[200~0123456789abcdef0123456789abcdef quit \033[201~')" >/dev/null; sleep 0.7; "$bin" act -b "$list" >/dev/null 2>&1; echo $?)"
"$bin" act -b "$list" quit; sleep 0.7
is "it ends" 0 "$("$bin" ls | grep -c "$list ")"
view=$(made new -n view --open "$dir/things/a.txt")
has "a file opens in a new session" "$view" "hello there"
"$bin" act -b "$view" show "$dir/things/c.json"; has "the viewer shows another" "$view" '"k": ['
"$bin" act -b "$view" find true; has "and finds" "$view" "true"
"$bin" send -b "$view" e >/dev/null; sleep 0.7; is "and ends with a key of the user's own" 0 "$("$bin" ls | grep -c "$view ")"
sh=$(made new -n shell)
is "a shell does nothing by name" 1 "$("$bin" act -b "$sh" >/dev/null 2>&1; echo $?)"
folder=$("$bin" split -b "$sh" --open "$dir/things"); has "a folder opens as a list" "$folder" "it's b.csv"
is "one that is not there" "rexcee: $dir/none is not there" "$("$bin" split -b "$sh" --open "$dir/none" 2>&1)"
is "keys are listed" 1 "$("$bin" act --list | grep -c '^  above  *x left backspace h ')"
is "wrong ones are told" 1 "$(printf 'files-key x = fly\n' > "$dir/wrong"; REXCEE_CONFIG=$dir/wrong "$bin" config check 2>&1 | grep -c 'does nothing called fly')"
"$bin" files </dev/null >"$dir/said" 2>&1; is "without a terminal it says so" "rexcee: this fills a terminal, and there is none" "$(cat "$dir/said")"
"$bin" view "$dir/none" 2>"$dir/said"; is "a file that is not there" "rexcee: $dir/none cannot be read" "$(cat "$dir/said")"
exit $failed
