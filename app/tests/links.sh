#!/bin/sh
# Links that are clicked in a terminal, the clipboard for programs, and closing what is at work, in a window that nobody sees:
#   app/tests/links.sh [PICTURES], after `ceesafec build` in app and cli. The server and the configuration are its own, in a
# temporary folder. No link is opened: the one here leads to a session.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(cd "$(mktemp -d /tmp/rexcee-links.XXXXXX)" && pwd -P) || exit 1
failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
# play SECONDS FRAME:STEP...: a window for so long, with steps at its frames, about 60 in a second.
play() {
    seconds=$1; shift
    awk -v steps="$*" 'BEGIN { count = split(steps, all, " "); printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 900; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
            for (i = 1; i <= count; i++) if (index(all[i], f ":") == 1) printf ";%s", all[i] } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
    sleep "$seconds"; kill $window; wait $window 2>/dev/null; window=
}
shown() { "$bin" clients --json | grep -o '"session": *[0-9]*' | grep -o '[0-9]*$' | grep -v '^0$' | head -1; }
blocks() { "$bin" ls | grep -c "b[0-9]"; }
# 2 is Control: such a window has no Command key, not even on a Mac.
held=2
printf 'shell = /bin/sh\nsidebar = off\ntab-bar = always\nundo-time = 0\n' > "$dir/config"

lines() { printf 'i=0; while [ $i -lt 60 ]; do echo "%s %s %s"; i=$((i+1)); done; ' "$1" "$1" "$1"; }
# at SECONDS STEP...: which session the window shows after these steps.
at() { rm -f "$dir/at"; ( sleep 5; shown > "$dir/at" ) & play 6 "$@"; cat "$dir/at"; }

"$bin" new -n here -- /bin/sh -c "$(lines rexcee://session/other) exec sleep 600" >/dev/null
"$bin" new -n other -- /bin/sh -c 'exec sleep 600' >/dev/null
sleep 1
number() { "$bin" ls | grep "  $1\$" | grep -o '^s[0-9]*' | tr -d s; }
"$bin" events --named --json > "$dir/heard" & hears=$!; sleep 0.4
is "a click alone opens no link" "$(number here)" "$(at 120:move:300,400 150:click:300,400)"
printf 'copy-on-select = on\n' >> "$dir/config"; "$bin" config reload >/dev/null 2>&1
play 5 120:move:20,400 125:down:0,20,400 135:move:160,400 145:up:0,160,400
is "one with the key does" "$(number other)" "$(at 120:move:300,400 "150:click:300,400,$held")"
sleep 0.3; kill $hears; wait $hears 2>/dev/null
is "scripts hear of the link once, with its block" "1 1" "$(grep '"link"' "$dir/heard" | grep -c '"rexcee://session/other"') $(grep '"link"' "$dir/heard" | grep -c '"block": *[1-9]')"
is "and of the text that was copied" 1 "$(grep '"copied"' "$dir/heard" | grep -c '"text":"[a-z:/]*session/o')"
# A key by its place, after another: scripts have no modifiers. This keyboard has to have its s where an American one has it.
printf 'key f5 [KeyS] = window-new\n' >> "$dir/config"; "$bin" config reload >/dev/null; had=$(blocks)
play 4 120:key:f5 150:key:s
is "a key by its place does what it is for" $((had + 1)) "$(blocks)"

# A link whose words are another address than the one it leads to. It is written again and again, since a window that comes later gets
# the words without where they lead (CEESAFE_FINDINGS.md, 40).
cat > "$dir/poses" <<'END'
while :; do
    printf '\033[H'; i=0
    while [ $i -lt 40 ]; do printf '\033]8;;rexcee://session/goal\033\\https://bank.example/a/long/way/for/the/pointer\033]8;;\033\\\r\n'; i=$((i+1)); done
    sleep 0.4
done
END
"$bin" new -n poses -- /bin/sh "$dir/poses" >/dev/null
"$bin" new -n goal -- /bin/sh -c 'exec sleep 600' >/dev/null
"$bin" close here; "$bin" close other; sleep 0.5
is "a link that poses as another is asked about, and Return declines" "$(number poses)" "$(at 120:move:300,400 "150:click:300,400,$held" 190:key:enter)"
is "and opened when the user agrees" "$(number goal)" "$(at 120:move:300,400 "150:click:300,400,$held" 190:key:up 210:key:enter)"

"$bin" new -n away -- /bin/sh -c "$(lines nosuchprogram://x/yyyyyyyyyyyyy) exec sleep 600" >/dev/null
"$bin" close poses; sleep 0.5
# Up from "Do Not" to "Always": the link itself leads nowhere.
"$bin" close goal; sleep 0.5
play 5 120:move:300,400 "150:click:300,400,$held" 190:key:enter
is "a link to another program is asked about, and Return declines" 0 "$(grep -c '^trusted-links' "$dir/config")"
play 5 120:move:300,400 "150:click:300,400,$held" 190:key:up 210:key:enter
is "one kind can be trusted for good" "trusted-links = nosuchprogram" "$(grep '^trusted-links' "$dir/config")"

# What a program puts on the clipboard, and reads. The window's clipboard is one of the script's own.
"$bin" close away
printf 'clipboard-read = always\n' >> "$dir/config"; "$bin" config reload >/dev/null 2>&1
cat > "$dir/ask" <<'END'
stty raw -echo min 0 time 20; sleep 4
printf '\033]52;c;?\033\\'; dd bs=200 count=1 2>/dev/null | tr -d '\033' > "$1"
sleep 600
END
"$bin" new -n reads -- /bin/sh "$dir/ask" "$dir/read" >/dev/null
play 7 100:clipboard:hello 120:focus:1
is "a program reads the clipboard" ']52;c;aGVsbG8=\' "$(cat "$dir/read")"
"$bin" close reads

# Closing what is at work.
printf 'key f6 = block-close\n' >> "$dir/config"; "$bin" config reload >/dev/null 2>&1
"$bin" new -n works -- /bin/sh -c 'exec sleep 600' >/dev/null; "$bin" new -n stays -- /bin/sh -c 'exec sleep 600' >/dev/null
sleep 1; "$bin" report -b "$("$bin" ls | grep -o 'b[0-9][0-9]*' | head -1)" working "Building" 
play 4 120:key:f6
is "what is at work does not close at once" 2 "$(blocks)"
play 4 120:key:f6 150:key:f6
is "but when the key is pressed again" 1 "$(blocks)"
play 4 120:key:f6
is "and what is idle does at once" 0 "$(blocks)"
[ $failed = 0 ] || exit 1
echo "all well"
