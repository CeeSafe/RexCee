#!/bin/sh
# Files of a block whose program is on another computer, beside those of this one: what is dropped on it, and clicks on names.
#   app/tests/farther.sh, after `ceesafec build` in app and cli. Another computer is a second server here, with a script in place of ssh.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(cd "$(mktemp -d /tmp/rexcee-farther.XXXXXX)" && pwd -P); failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config REXCEE_SSH=$dir/ssh
unset REXCEE_BLOCK BROWSER
far() { REXCEE_SOCKET=$dir/far "$bin" "$@"; }
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; far server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
# until WHAT WANTED COMMAND…: what the command prints comes to be that.
until_is() {
    what=$1; wanted=$2; shift 2; i=0
    while [ "$("$@" 2>/dev/null)" != "$wanted" ] && [ $i -lt 60 ]; do sleep 0.3; i=$((i + 1)); done
    is "$what" "$wanted" "$("$@" 2>/dev/null)"
}
# opened STEPS…: a window that takes FRAME:STEP.
opened() {
    awk -v steps="$*" 'BEGIN { n = split(steps, all, " "); printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 4000; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
            for (i = 1; i <= n; i++) if (index(all[i], f ":") == 1) { gsub("_", " ", all[i]); printf ";%s", all[i] } } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
}
shut() { kill $window 2>/dev/null; wait $window 2>/dev/null; window=; }
theirs() { far ls | grep -c ' b[0-9]'; }
here() { "$bin" ls | grep -c ' b[0-9]'; }
shown() { "$bin" capture -b "$b" --trim | tr -d '\n' | grep -c "$1"; }
printf 'shell = /bin/sh\nhost far = me@far\n' > "$dir/config"
printf '#!/bin/sh\nexec env REXCEE_SOCKET=%s "%s" pipe\n' "$dir/far" "$bin" > "$dir/ssh"; chmod +x "$dir/ssh"
mkdir "$dir/my files" "$dir/their"; echo one > "$dir/my files/one"; echo two > "$dir/two"; : > "$dir/none"
head -c 3000000 /dev/zero | tr '\0' x > "$dir/long"
echo there > "$dir/their/notes.txt"; echo older > "$dir/their/two"

"$bin" new -n here -c "$dir" >/dev/null; b=$("$bin" split --on far); sleep 2
"$bin" send -b "$b" --enter "cd '$dir/their'; clear" >/dev/null; sleep 1.5
opened "300:drop:900,400:$dir/two|$dir/my_files/one|$dir/none|$dir/long"
until_is "a file that is dropped on another computer's shell is in its folder" one cat "$dir/their/one"
until_is "one whose name is taken has a number" two cat "$dir/their/2-two"
is "and the other stays" older "$(cat "$dir/their/two")"
until_is "a longer one is whole" 3000000 sh -c "wc -c < '$dir/their/long' | tr -d ' '"
until_is "their paths are written there" 1 shown "/their/2-two .*/their/one .*/their/none .*/their/long"
"$bin" send -b "$b" "$(printf '\025')" >/dev/null
"$bin" send -b "$b" --enter "sleep 7" >/dev/null; sleep 0.5
shut
opened "120:drop:900,400:$dir/two"
until_is "while a program runs it goes apart" 1 sh -c "ls '$dir/far.files' 2>/dev/null | grep -c '^two\$'"
shut; sleep 5

# 2 is Control, the key for links in such a window.
"$bin" send -b "$b" --enter "$(printf '\025')clear; i=0; while [ \$i -lt 60 ]; do echo ./notes.txt:3 ./notes.txt:3 ./notes.txt:3; i=\$((i+1)); done" >/dev/null; sleep 1
is "one block is there" 1 "$(theirs)"
opened "200:move:850,400" "300:click:850,400,2"
until_is "a click on a file's name there shows it in a block" 2 theirs
until_is "which is among those here" 3 here
c=$("$bin" ls | grep -o 'b[0-9][0-9]*' | tr -d b | sort -n | tail -1)
until_is "with what is in it" 1 sh -c "'$bin' capture -b b$c | grep -c '^there'"
shut; "$bin" close "b$c"
printf 'open .txt = %s/shows\n' "$dir" >> "$dir/config"
printf '#!/bin/sh\necho "mine: $1"; sleep 60\n' > "$dir/shows"; chmod +x "$dir/shows"
"$bin" config reload >/dev/null 2>&1; far config reload >/dev/null 2>&1
"$bin" send -b "$b" --enter "$(printf '\025')clear; i=0; while [ \$i -lt 60 ]; do echo $dir/their/notes.txt $dir/their/notes.txt; i=\$((i+1)); done" >/dev/null; sleep 1
opened "200:move:850,400" "300:click:850,400,2"; until_is "a kind with a program of its own" 3 here
c=$("$bin" ls | grep -o 'b[0-9][0-9]*' | tr -d b | sort -n | tail -1)
until_is "is opened with that" 1 sh -c "'$bin' capture -b b$c | grep -c '^mine: '"
shut

# In the window that shows the other computer, and one of this computer's own.
"$bin" new -n own -c "$dir" -- /bin/sh -c 'i=0; while [ $i -lt 60 ]; do echo ./two ./two ./two ./two ./two ./two ./two ./two ./two ./two; i=$((i+1)); done; sleep 600' >/dev/null
"$bin" close here; printf 'clicked-files = beside\n' >> "$dir/config"; "$bin" config reload >/dev/null 2>&1; sleep 1
opened "200:move:450,400" "300:click:450,400,2"; until_is "one of this computer opens in a block, if so configured" 2 here; shut
"$bin" close own
far new -n there -c "$dir/their" -- /bin/sh -c 'i=0; while [ $i -lt 60 ]; do echo ./two ./two ./two ./two ./two ./two ./two ./two ./two ./two; i=$((i+1)); done; sleep 600' >/dev/null; sleep 1
before=$(theirs); opened "60:click:60,47" "500:move:450,400" "700:click:450,400,2"
until_is "and one where the window shows the other computer" $((before + 1)) theirs; shut

# What is apart has a limit.
printf 'sent-files-limit = 1\n' >> "$dir/config"; far config reload >/dev/null 2>&1; sleep 0.5
is "one that is too long is refused" 1 "$(far api file.begin '{"name":"big","size":2000000}' 2>&1 | grep -c sent-files-limit)"
head -c 900000 /dev/zero > "$dir/far.files/old"; touch -t 202001010000 "$dir/far.files/old"
far api file.begin '{"name":"new","size":400000}' >/dev/null; sleep 0.5
is "the oldest goes when there is no room" 0 "$(ls "$dir/far.files" | grep -c '^old$')"
is "and the half of one whose sender is gone" 0 "$(ls "$dir/far.files" | grep -c '^new$')"
[ $failed = 0 ] || exit 1
echo "all well"
