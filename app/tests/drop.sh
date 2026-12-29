#!/bin/sh
# Files that are dropped on a window that nobody sees, and links that programs open: what counts is what the block's program is given.
#   app/tests/drop.sh, after `ceesafec build` in app and cli. Another computer is a second server here, with a script in place of ssh.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-drop.XXXXXX); failed=0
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
# What a block's program was given, a line that has no end yet too.
given() { cat "$dir/$1"; }
names() { tr ' ' '\n' < "$dir/$1" | sed 's|.*/||' | tr '\n' ' ' | sed 's/ *$//'; }
listens='stty raw -echo; exec cat >'
printf 'shell = /bin/sh\nhost far = me@far\n' > "$dir/config"
printf '#!/bin/sh\nexec env REXCEE_SOCKET=%s "%s" pipe\n' "$dir/far" "$bin" > "$dir/ssh"; chmod +x "$dir/ssh"
mkdir "$dir/my files"; echo one > "$dir/my files/one"; echo two > "$dir/two"; echo three > "$dir/three"

"$bin" new -n here -- /bin/sh -c "$listens '$dir/left'" >/dev/null
"$bin" split -- /bin/sh -c "$listens '$dir/right'" >/dev/null
sleep 1
opened "90:dragover:450,400:2" "100:drop:450,400:$dir/my_files/one|$dir/two" "160:drop:900,400:$dir/three"
until_is "two files are written into the block they are dropped on" "'$dir/my files/one' $dir/two " given left
until_is "and one into the other block" "$dir/three " given right
shut

far new -n there -- /bin/sh -c "$listens '$dir/sent'" >/dev/null; sleep 1
opened 100:click:60,47 "500:drop:600,400:$dir/my_files/one|$dir/two|$dir/three"
until_is "three files reach the other computer, one after another" "one two three" names sent
for f in one two three; do is "$f is whole there" "$f" "$(find "$dir/far.files" -name "$f" -exec cat {} +)"; done
# The window asks before it opens what another computer sent, so nothing opens here.
far new -n link -- /bin/sh -c "echo \"\$BROWSER\" > '$dir/browser'; \"\$BROWSER\" https://example.com/ >/dev/null 2>&1; echo \$? > '$dir/link'; sleep 60" >/dev/null
until_is "programs have a browser of ours" "$dir/far.bin/rexcee-open" given browser
until_is "which gives an address to the window" 0 given link
echo 'links-to-window = off' >> "$dir/config"; "$bin" config reload >/dev/null 2>&1
"$bin" new -n plain -- /bin/sh -c "echo \"browser \$BROWSER\" > '$dir/plain'; sleep 60" >/dev/null
until_is "or none of ours, if so configured" "browser " given plain
"$bin" new -n own --env BROWSER=mine -- /bin/sh -c "echo \"\$BROWSER\" > '$dir/own'; sleep 60" >/dev/null
until_is "and one that was asked for stays" mine given own
shut
[ $failed = 0 ] || exit 1
echo "all well"
