#!/bin/sh
# Rules for the programs that start again: cli/tests/rules.sh, after `ceesafec build` in cli. It takes about a minute. Not as root,
# whose programs do not start again.
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee
dir=$(mktemp -d /tmp/rexcee-rules.XXXXXX); failed=0
export REXCEE_SOCKET=$dir/s REXCEE_CONFIG=$dir/config SHELL=/bin/sh
unset REXCEE_BLOCK
trap '"$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$3'"; failed=1;; esac; }
lacks() { case "$3" in *"$2"*) echo "FAIL $1: '$2' in '$3'"; failed=1;; *) echo "ok   $1";; esac; }
pid() { "$bin" server status | sed 's/.*"process":\([0-9]*\).*/\1/'; }
gone() { i=0; while kill -0 "$1" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done; }
again() { p=$(pid); "$bin" server stop >/dev/null; gone "$p"; "$bin" ls >/dev/null; }
start() { "$bin" new -n "$1" -c "$2" >/dev/null; "$bin" send -s "$1" --enter "$3"; }
shown() { "$bin" capture -s "$1"; }

mkdir "$dir/code" "$dir/other"
printf '#!/bin/sh\necho "began $* in $PWD" >> %s/began\necho ready; sleep 71\n' "$dir" > "$dir/dev"; chmod +x "$dir/dev"
cat > "$dir/config" <<END2
shell = /bin/sh
again sleep = never
again sleep 72 = ask
again sleep 73 = always in $dir/code
again dev * = always in $dir/code without --risky --model=
again cat = ask
END2
is "the rules are right" 0 "$("$bin" config check >/dev/null 2>&1; echo $?)"
# A server that a script starts in the background does not heed Ctrl+C. Its terminals' programs are to.
(trap '' INT QUIT HUP; "$bin" ls >/dev/null)
start asked "$dir" "sleep 72"; start inside "$dir/code" "sleep 73"; start outside "$dir/other" "sleep 73"
start never "$dir" "sleep 74"; start script "$dir/code" "../dev one --risky --model big 'two words'"
start piped "$dir" "cat | cat"; start over "$dir" "cat"; start given "$dir" "sleep 72"
# kept SESSION WHAT: waits until that is what would start again there.
kept() { i=0; while [ "$("$bin" resume -s "$1")" != "$2" ] && [ $i -lt 100 ]; do sleep 0.2; i=$((i + 1)); done; "$bin" resume -s "$1"; }
is "a program is noticed while it runs" "cat" "$(kept over cat)"
"$bin" send-key -s over ctrl+c; "$bin" resume --stay -s given -- echo mine >/dev/null; sleep 4
is "a program with a rule is noticed" "sleep 72" "$("$bin" resume -s asked)"
has "one that a shell runs, without what is not to come back" "dev one two words" "$("$bin" resume -s script)"
lacks "that is" "risky" "$("$bin" resume -s script)"
is "one in the folder of its rule" "sleep 73" "$("$bin" resume -s inside)"
is "but not elsewhere" "" "$("$bin" resume -s outside)"
is "nor one that is never to" "" "$("$bin" resume -s never)"
is "nor a part of a line" "" "$("$bin" resume -s piped)"
is "nor one that Ctrl+C has ended" "" "$(kept over "")"
is "what the user gave counts more" "echo mine" "$("$bin" resume -s given)"
rm -f "$dir/began"; again; i=0; while [ ! -e "$dir/began" ] && [ $i -lt 80 ]; do sleep 0.1; i=$((i + 1)); done; sleep 2
is "always starts it at once, in its folder" "began one two words in $(cd "$dir/code" && pwd -P)" "$(cat "$dir/began")"
has "and says so" "starts again: " "$(shown script)"
has "ask leaves it at the prompt" "Enter starts again: sleep 72" "$(shown asked)"
lacks "the others are left alone" "starts again" "$(shown never)$(shown outside)$(shown piped)$(shown over)"
has "one that runs again is known still" "sleep 73" "$("$bin" resume -s inside)"
sed 's/^again sleep 72.*/again sleep 72 = never/' "$dir/config" > "$dir/new"; mv "$dir/new" "$dir/config"
again; sleep 2
lacks "a rule that was changed counts at the next start" "Enter starts" "$(shown asked | tail -4)"
exit $failed
