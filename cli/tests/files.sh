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
"$bin" files </dev/null >"$dir/said" 2>&1; is "without a terminal it says so" "rexcee: this fills a terminal, and there is none" "$(cat "$dir/said")"
"$bin" view "$dir/none" 2>"$dir/said"; is "a file that is not there" "rexcee: $dir/none cannot be read" "$(cat "$dir/said")"
exit $failed
