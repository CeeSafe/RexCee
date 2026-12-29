#!/bin/sh
# Questions that programs ask in the window, answered with keys in one that nobody sees:
#   app/tests/ask.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-ask.XXXXXX) || exit 1; failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
cat > "$dir/config" <<'END'
shell = /bin/sh
command branch "New Branch…"
  let made = call client.ask title: "New branch", value: "feature/"
  if made.answer
    return "made " + made.answer
  end
  return made.why
end
command pick "Pick"
  let made = call client.ask title: "Which?", items: ["a\tFirst\tone", "b\tSecond"]
  return made.answer
end
END
# opens STEPS…: the window, which does the steps as soon as a question is there; `asks` puts one.
opens() {
    awk -v steps="$*" 'BEGIN { n = split(steps, all, " "); printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 2000; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
            for (i = 1; i <= n; i++) if (index(all[i], f ":") == 1) { gsub("_", " ", all[i]); printf ";%s", all[i] } } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
    i=0; while [ "$("$bin" clients 2>/dev/null | wc -l)" -lt 1 ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
}
shuts() { kill $window 2>/dev/null; wait $window 2>/dev/null; window=; }
# asks WHAT WANTED STEPS -- WORDS: the answer's lines with `|` between, and the status.
asks() {
    what=$1; wanted=$2; opens "$3"; shift 3
    said=$("$@" 2>&1; echo "=$?"); shuts
    is "$what" "$wanted" "$(printf %s "$said" | tr '\n' '|')"
}

"$bin" new -n here >/dev/null
is "without a window there is an error" 1 "$("$bin" ask What 2>&1 | grep -c 'no window is open')"
asks "a text" "main|=0" "200:type:main 230:key:enter" "$bin" ask "Which branch?"
asks "a text that is there to begin with" "feature/x|=0" "200:type:x 230:key:enter" "$bin" ask --value feature/ "Which branch?"
asks "an empty one is an answer too" "|=0" "200:key:enter" "$bin" ask "Say nothing"
asks "Escape gives none" "=1" "200:key:escape" "$bin" ask "Which branch?"
asks "one of a list" "banana|=0" "200:key:down 230:key:enter" "$bin" ask Fruit apple banana cherry
asks "one that was looked for" "cherry|=0" "200:type:err 230:key:enter" "$bin" ask Fruit apple banana cherry
asks "a click takes one too" "banana|=0" "200:click:550,195" "$bin" ask Fruit apple banana cherry
asks "several" "apple|cherry|=0" "200:key:enter 215:key:down 230:key:down 245:key:enter 260:key:down 275:key:enter" \
    "$bin" ask --several Fruit apple banana cherry
asks "none of several" "=0" "200:key:up 230:key:enter" "$bin" ask --several Fruit apple banana
asks "a text that is no item" "kiwi|=0" "200:type:kiwi 230:key:enter" "$bin" ask --other Fruit apple banana
asks "items from the input" "2|=0" "200:type:two 230:key:enter" sh -c "printf '1\tone\tx\n2\ttwo\n' | \"$bin\" ask Number -"
asks "nothing in time" "=124" "" "$bin" ask --for 1s "Too late?"
asks "a command of the configuration asks" "made feature/y|=0" "200:type:y 230:key:enter" "$bin" do branch
asks "and hears that there is no answer" "dismissed|=0" "200:key:escape" "$bin" do branch
asks "one has what stands before the tab" "b|=0" "200:type:sec 230:key:enter" "$bin" do pick
asks "the same twice is an error" "=1" "" sh -c "\"$bin\" ask Fruit apple apple >/dev/null 2>&1"

# Two at once come one after the other.
opens "200:type:one 230:key:enter 330:type:two 360:key:enter"
"$bin" ask First > "$dir/first" & a=$!; sleep 0.3; "$bin" ask Second > "$dir/second"; wait $a; shuts
is "two at once" "one two" "$(cat "$dir/first") $(cat "$dir/second")"
# The window goes, or the one who asked.
opens ""; "$bin" ask --json Gone > "$dir/gone" & a=$!; sleep 2; shuts; wait $a
is "a window that closes gives none" 1 "$(grep -c closed "$dir/gone")"
opens "1900:type:echo_still-\$((40+2)) 1950:key:enter"; "$bin" ask Left >/dev/null 2>&1 & a=$!; sleep 1.5; kill $a; wait $a 2>/dev/null
b=$("$bin" ls | grep -o 'b[0-9]*' | head -1); i=0
while [ "$("$bin" capture -b "$b" --trim | grep -c '^still-42')" = 0 ] && [ $i -lt 100 ]; do sleep 0.2; i=$((i + 1)); done
is "without the one who asked the terminal has the keys again" 1 "$("$bin" capture -b "$b" --trim | grep -c '^still-42')"
shuts
exit $failed
