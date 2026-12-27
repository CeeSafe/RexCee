#!/bin/sh
# Drives a real server on a socket of its own: cli/tests/live.sh, after `ceesafec build` in cli.
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee
dir=$(mktemp -d /tmp/rexcee-live.XXXXXX)
export REXCEE_SOCKET=$dir/s SHELL=/bin/sh
unset REXCEE_BLOCK
failed=0
trap '"$bin" server stop >/dev/null 2>&1; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$3'"; failed=1;; esac; }

"$bin" server status >/dev/null 2>&1; is "no server yet" 1 $?
session=$("$bin" new -n work -c /tmp); has "a session is made" s "$session"
"$bin" send --enter 'echo $((40+2)) $REXCEE_BLOCK $TERM_PROGRAM'; sleep 0.5
has "a shell runs what is typed" "42 1 RexCee" "$("$bin" capture --trim)"
"$bin" run --wait -- sh -c 'exit 7'; is "the status comes through" 7 $?
"$bin" run --wait -- true; is "a quick program is not missed" 0 $?
"$bin" run --wait -- sh -c 'kill -9 $$'; is "so does a signal" 137 $?
kept=$("$bin" split --keep-open --label kept -- printf '%s|' "it's" 'a  b' '$HOME'); sleep 0.4
has "arguments stay as they are" "it's|a  b|\$HOME|" "$("$bin" capture -b "$kept")"
has "a kept block is told as ended" "(ended)" "$("$bin" ls)"
"$bin" close kept; is "by its label it is closed" 0 $?
"$bin" split --way down --label two -- cat >/dev/null
"$bin" send -b two hello; "$bin" send-key -b two enter; sleep 0.3
is "cat answers" "hello
hello" "$("$bin" capture -b two --trim)"
"$bin" focus -b two up; "$bin" zoom -b two --on
has "zoomed" "(zoomed)" "$("$bin" ls)"
"$bin" send-key -b two ctrl+c; sleep 0.4
case "$("$bin" ls)" in *two*) # interrupted soon after its start: it stays to be read
  "$bin" close two;; esac
"$bin" run -n big --no-focus --keep-open --wait -- sh -c 'i=0; while [ $i -lt 20000 ]; do echo line$i; i=$((i+1)); done'
last=$("$bin" capture -b big --trim | tail -1); is "much output is kept to its end" line19999 "$last"
"$bin" capture -b "b${session#s}" >/dev/null 2>&1; is "a block's letter finds no session" 1 $?
"$bin" capture -b nothing >/dev/null 2>&1; is "a wrong name is an error" 1 $?
"$bin" server run >/dev/null 2>&1; is "no second server" 1 $?
pid=$("$bin" server status | sed 's/.*"process":\([0-9]*\).*/\1/')
sleep 1; echo "     processor time after a second of rest: $(ps -o time= -p "$pid"), memory $(ps -o rss= -p "$pid") KB"
"$bin" close work; is "nothing is left" "" "$("$bin" ls)"
"$bin" server stop >/dev/null; sleep 0.3
kill -0 "$pid" 2>/dev/null; is "the server ended" 1 $?
exit $failed
