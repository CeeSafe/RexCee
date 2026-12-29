#!/bin/sh
# Floating blocks that are put away, keys with words after their command, and focus around the edges:
#   app/tests/floats.sh, after `ceesafec build` in app and cli. The server and the configuration are its own, in a temporary folder.
root=$(cd "$(dirname "$0")/../.." && pwd); bin=$root/cli/out/rexcee; window=
dir=$(mktemp -d /tmp/rexcee-floats.XXXXXX) || exit 1
failed=0
export REXCEE_SOCKET=$dir/near REXCEE_CONFIG=$dir/config
unset REXCEE_BLOCK
trap 'kill $window 2>/dev/null; "$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
until_is() {
    what=$1; wanted=$2; shift 2; i=0
    while [ "$("$@" 2>/dev/null)" != "$wanted" ] && [ $i -lt 60 ]; do sleep 0.2; i=$((i + 1)); done
    is "$what" "$wanted" "$("$@" 2>/dev/null)"
}
# The block with the keys, and how many are put away.
focused() { "$bin" api state.get | tr -d ' \n' | sed 's/.*"focused":\([0-9]*\).*/\1/'; }
away() { "$bin" ls | grep -c "put away"; }
given() { tr "\\001\\r" "A|" < "$dir/got"; }
# asked METHOD BLOCK [WAY]: what a method of a block answers, and whether it was refused.
asked() {
    params='{"block":'$2${3:+',"way":"'$3'"'}'}'
    if out=$("$bin" api "$1" "$params" 2>/dev/null); then echo "$out" | tr -dc 0-9; else echo refused; fi
}
number() { echo "$1" | tr -dc 0-9; }
cat > "$dir/config" <<END
shell = /bin/sh
command greet "Greet"
  say "hello " + args.name
end
key f5 = send-text "typed by f5"
key f6 = send-key ctrl-a enter
key f8 g = send-text "after b"
key f7 = greet name=you
END

"$bin" new -n here -- /bin/sh -c "stty raw -echo; exec cat > '$dir/got'" >/dev/null
first=$(focused)
one=$(number "$("$bin" float -b "$first" -- cat)"); two=$(number "$("$bin" float -b "$first" -- cat)")
is "the last that floats has the keys" "$two" "$(focused)"
asked block.away $two >/dev/null
is "one that is put away gives them to the next" "$one 1" "$(focused) $(away)"
"$bin" focus -b "$two"; is "and comes back with them" "$two 0" "$(focused) $(away)"
asked block.lower $two >/dev/null; is "one under the others leaves them to the top" "$one" "$(focused)"
is "one that does not float cannot be put away" refused "$(asked block.away $first)"

# opened STEPS…: a window that takes FRAME:STEP.
opened() {
    awk -v steps="$*" 'BEGIN { n = split(steps, all, " "); printf "0:resize:1100,720;0:scale:1"
        for (f = 1; f < 5000; f++) { printf ";%d:scale:%s", f, f % 2 ? "1.00005" : "1"
            for (i = 1; i <= n; i++) if (index(all[i], f ":") == 1) printf ";%s", all[i] } }' > "$dir/script"
    CEESAFE_WINDOW_SCRIPT=$dir/script "$root/app/out/rexcee_app" & window=$!
}
shut() { kill $window 2>/dev/null; wait $window 2>/dev/null; window=; }
"$bin" focus -b "$first"
opened 80:key:f5 100:key:f6 120:key:f8 130:key:g
until_is "keys write texts and press keys" "typed by f5A|after b" given
"$bin" do floats-away; until_is "all are put away by the window" 2 away
"$bin" do floats-away; until_is "and shown again" 0 away
"$bin" focus -b "$first"; sleep 0.3
"$bin" do 'send-text more'; until_is "do has words too" "typed by f5A|after bmore" given
is "but none that make no sense" 1 "$("$bin" do 'scroll up' >/dev/null 2>&1; echo $?)"
is "nor any after a command without" 1 "$("$bin" do 'sidebar now' >/dev/null 2>&1; echo $?)"
is "the user's own takes its values" "hello you" "$("$bin" do greet name=you)"

shut
# Both float at the usual place, so that their buttons are in the same.
opened 80:click:955,131
until_is "a click on its button puts one away" 1 away
shut
opened 80:click:1060,700
until_is "and one on its name brings it back" 0 away
shut

"$bin" new -n edges >/dev/null; a=$("$bin" api state.get | tr -d ' \n' | grep -o '"focused":[0-9]*' | tail -1 | tr -dc 0-9)
b=$(number "$("$bin" split -b "$a")"); "$bin" focus -b "$b"
is "at the edge there is no block" refused "$(asked block.focus $b right)"
echo 'focus-wraps = on' >> "$dir/config"; "$bin" config reload >/dev/null
is "but around it" "$a" "$(asked block.focus $b right)"
[ $failed = 0 ] || exit 1
echo "all well"
