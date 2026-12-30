#!/bin/sh
# Sessions that come back when the server starts again: cli/tests/kept.sh, after `ceesafec build` in cli. It takes about a minute.
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee
dir=$(mktemp -d /tmp/rexcee-kept.XXXXXX); failed=0
export REXCEE_SOCKET=$dir/s REXCEE_CONFIG=$dir/config SHELL=/bin/sh
unset REXCEE_BLOCK
trap '"$bin" server stop >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$3'"; failed=1;; esac; }
lacks() { case "$3" in *"$2"*) echo "FAIL $1: '$2' in '$3'"; failed=1;; *) echo "ok   $1";; esac; }
pid() { "$bin" server status | sed 's/.*"process":\([0-9]*\).*/\1/'; }
gone() { i=0; while kill -0 "$1" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done; echo $((i < 50)); }
mode() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"; }

mkdir "$dir/place"
"$bin" new -n work -c "$dir/place" >/dev/null
"$bin" send --enter 'printf "\033[31mbefore\033[0m\n"'; "$bin" wait --text before --for 5s
"$bin" split --way down --ratio 30 --label tail --env SECRET=hidden -- sh -c 'echo ran-once >> '"$dir"'/ran; echo shown; sleep 77' >/dev/null
"$bin" wait -b tail --text shown --for 5s
"$bin" run -n second -- cat >/dev/null; "$bin" send -w second --enter meow; "$bin" wait -w second --text meow --for 5s; "$bin" place second first; "$bin" new -n other -c /tmp >/dev/null
was=$("$bin" ls | sed 's/  */ /g' | cut -d' ' -f1-4 | grep -v ' b'); blocks=$("$bin" ls | grep -o ' b[0-9][0-9]*')
p=$(pid); "$bin" server stop >/dev/null; is "the server stops" 1 "$(gone "$p")"
is "its folder is the user's alone" 700 "$(mode "$dir/s.kept")"
is "and so are the files" "600" "$(for f in "$dir"/s.kept/*; do mode "$f"; done | sort -u)"
is "neither words nor variables are kept" "" "$(grep -l -e hidden -e 'sleep 77' "$dir"/s.kept/*)"
now=$("$bin" ls | sed 's/  */ /g' | cut -d' ' -f1-4 | grep -v ' b')
is "sessions and windows come back in their order" "$was" "$now"
is "and the blocks with their numbers" "$blocks" "$("$bin" ls | grep -o ' b[0-9][0-9]*')"
has "in their folders" "$(basename "$dir")/place" "$("$bin" ls)"
has "with what they showed" "before" "$("$bin" capture -b b1)"
has "in its colours" "38;5;1mbefore" "$("$bin" capture -b b1 --format ansi)"
has "and what ran is told" "cat was running" "$("$bin" capture -w second)"
lacks "but not a shell" "was running" "$("$bin" capture -b b1)"
is "but it did not run again" 1 "$(wc -l < "$dir/ran" | tr -d ' ')"
"$bin" send -b tail --enter 'echo $((6*7)) anew'; "$bin" wait -b tail --text "42 anew" --for 5s; is "a shell is there" 0 $?
new=$("$bin" new -n third -c /tmp); lacks "no number is given twice" "$new " "$was "

sleep 3; p=$(pid); kill -9 "$p"; gone "$p" >/dev/null
has "after a crash the sessions are there" third "$("$bin" ls)"
"$bin" send -b b1 --enter 'echo last words'; "$bin" wait -b b1 --text "last words" --for 5s; sleep 0.3
p=$(pid); kill "$p"; is "told to end by the system, it does" 1 "$(gone "$p")"
has "and has kept the last" "last words" "$("$bin" capture -b b1)"
"$bin" run -s other --wait -- sh -c 'kill $$; sleep 5' >/dev/null; is "programs end when told, as before" 143 $?

"$bin" close work; sleep 3; is "what is closed is forgotten" "" "$(ls "$dir/s.kept" | grep '^b1$')"
printf 'keep-sessions = layout\n' > "$dir/config"; "$bin" config reload
is "with the layout alone no past is there" "" "$(ls "$dir/s.kept" | grep '^b')"
p=$(pid); "$bin" server stop >/dev/null; gone "$p" >/dev/null
has "the layout comes back" other "$("$bin" ls)"
printf 'keep-sessions = nothing\n' > "$dir/config"; "$bin" config reload
is "with nothing there is no folder" 1 "$([ -e "$dir/s.kept" ]; echo $?)"
p=$(pid); "$bin" server stop >/dev/null; gone "$p" >/dev/null
is "and nothing comes back" "" "$("$bin" ls)"

: > "$dir/config"; "$bin" config reload
# Programs that start again. The one in `back` gives its command itself; `gone` ends after that; `mine` has one from its prompt.
cat > "$dir/prog" <<END
#!/bin/sh
[ -n "\$1" ] && echo "again with \$1" >> $dir/again
$bin resume -- $dir/prog "it's back"
echo ready; sleep \${2:-70}
END
chmod +x "$dir/prog"
"$bin" new -n back >/dev/null; "$bin" send -s back --enter "$dir/prog"; "$bin" wait -s back --text ready --for 5s
"$bin" new -n gone >/dev/null; "$bin" send -s gone --enter "$dir/prog '' 1; echo over\$((1+1))"; "$bin" wait -s gone --text over2 --for 8s
"$bin" new -n mine >/dev/null; "$bin" send -s mine --enter "$bin resume -- echo by hand; echo set\$((1+1))"; "$bin" wait -s mine --text set2 --for 5s; sleep 1
is "a program gives its command" "$dir/prog it's back" "$("$bin" resume -s back)"
is "that goes when the program ends" "" "$("$bin" resume -s gone)"
is "one given at the prompt stays" "echo by hand" "$("$bin" resume -s mine)"
"$bin" api block.resume '{"block":'"$("$bin" ls | sed -n '/mine/,$p' | grep -o ' b[0-9]*' | head -1 | tr -d ' b')"',"command":["echo a\nrm b"]}' >/dev/null 2>&1; is "a command cannot press Enter" 1 $?
lacks "clients are not told of it" "by hand" "$("$bin" api state.get)"
again() { p=$(pid); "$bin" server stop >/dev/null; gone "$p" >/dev/null; "$bin" ls >/dev/null; }
again; "$bin" wait -s back --text "it'\\''s back'" --for 8s; is "after a restart it stands at the prompt" 0 $?
sleep 1; is "and does not run by itself" "" "$(cat "$dir/again" 2>/dev/null)"
"$bin" send-key -s back enter; "$bin" wait -s back --text ready --for 8s; sleep 1
is "Enter runs it" "again with it's back" "$(cat "$dir/again")"
printf 'resume-programs = always\n' > "$dir/config"; "$bin" config reload; rm "$dir/again"
again; i=0; while [ ! -e "$dir/again" ] && [ $i -lt 80 ]; do sleep 0.1; i=$((i + 1)); done
is "with always it runs at once" "again with it's back" "$(cat "$dir/again" 2>/dev/null)"
printf 'resume-programs = never\n' > "$dir/config"; "$bin" config reload; rm -f "$dir/again"
again; sleep 2; is "with never it does not" "" "$(cat "$dir/again" 2>/dev/null)$("$bin" resume -s back)"
"$bin" close back; "$bin" close gone; "$bin" close mine
: > "$dir/config"; "$bin" config reload
"$bin" new -n quiet >/dev/null; "$bin" api session.fold '{"session":'"$("$bin" ls | sed -n 's/^s\([0-9]*\)  quiet.*/\1/p')"'}' >/dev/null
"$bin" api window.mute '{"window":'"$("$bin" ls | sed -n '/quiet/,$p' | grep -o ' w[0-9]*' | head -1 | tr -d ' w')"'}' >/dev/null
again; said=$("$bin" api state.get)
is "a folded session stays folded" 1 "$(echo "$said" | grep -o '"folded":true' | wc -l | tr -d ' ')"
is "and a muted window muted" 1 "$(echo "$said" | grep -o '"muted":true' | wc -l | tr -d ' ')"
"$bin" api session.close '{"session":'"$("$bin" ls | sed -n 's/^s\([0-9]*\)  quiet.*/\1/p')"',"undo":true}' >/dev/null; "$bin" api state.undo >/dev/null; is "one that is brought back is still folded" 1 "$("$bin" api state.get | grep -o '"folded":true' | wc -l | tr -d ' ')"
"$bin" close quiet
printf '#!/bin/sh\nOWN=own-shell exec /bin/sh -i\n' > "$dir/other"; chmod +x "$dir/other"
"$bin" new -n shells --shell "$dir/other" >/dev/null
told() { "$bin" send -s shells --enter "echo $1:\${OWN:-usual}:$1"; "$bin" wait -s shells --text "$1:[a-z]" --regex --for 5s 2>/dev/null; sleep 1; "$bin" capture -s shells --trim | grep -o "$1:[a-z-]*:$1" | tail -1; }
again; is "a block that had another shell has it again" one:own-shell:one "$(told one)"
again; is "also the next time" two:own-shell:two "$(told two)"
rm "$dir/other"; again; is "and the usual one when that is gone" three:usual:three "$(told three)"
"$bin" close shells; "$bin" new -n one >/dev/null
p=$(pid); "$bin" server stop --forget >/dev/null; gone "$p" >/dev/null
is "a server that is to forget does" "" "$("$bin" ls)"
"$bin" new -n one >/dev/null; p=$(pid); "$bin" server stop >/dev/null; gone "$p" >/dev/null
for broken in '{"version":1,"state":{"revision":1,"sessions":[{"id":1,"label":"x","active":2,"windows":[{"id":2,"focused":9,"layout":{"block":9}}]}],"blocks":[]}}' 'no JSON' ''; do
    printf '%s' "$broken" > "$dir/s.kept/sessions.json"
    is "a broken file is passed over" "" "$("$bin" ls)"
    p=$(pid); "$bin" server stop >/dev/null; gone "$p" >/dev/null
done
"$bin" ls; p=$(pid); kill "$p"; is "an idle server ends soon too" 1 "$(gone "$p")"
exit $failed
