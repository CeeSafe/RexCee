#!/bin/sh
# A control group for each block, and what is left when memory runs out: IN_CONTAINER=yes cli/tests/groups.sh, on
# Linux, as root in a container of its own whose /sys/fs/cgroup may be written to: all that runs there is moved. It plays the service
# that systemd would start. Without that word it does nothing.
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee; root=/sys/fs/cgroup; own=$root/rexcee.service
if [ "$(uname)" != Linux ] || [ "$IN_CONTAINER" != yes ] || ! mkdir "$own" 2>/dev/null; then echo "left out: this is for a container"; exit 0; fi
dir=$(mktemp -d /tmp/rexcee-groups.XXXXXX) || exit 1; failed=0
export REXCEE_SOCKET=$dir/s REXCEE_CONFIG=$dir/config SHELL=/bin/sh
unset REXCEE_BLOCK
trap '"$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"; find "$own" -depth -type d -exec rmdir {} + 2>/dev/null' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
lives() { case "$(sed -n 's/^State:[^A-Z]*//p' "/proc/$1/status" 2>/dev/null)" in ''|Z*) echo no;; *) echo yes;; esac; }
# Groups below one that has programs are not counted: ours go aside.
mkdir "$root/rest"; for p in $(cat "$root/cgroup.procs"); do echo "$p" > "$root/rest/cgroup.procs"; done 2>/dev/null
echo +memory > "$root/cgroup.subtree_control" || echo "memory cannot be counted here"

sh -c "echo \$\$ > $own/cgroup.procs; exec '$bin' server run" >/dev/null 2>&1 & server=$!
sleep 1; is "the server runs" yes "$(lives $server)"
is "in a group of its own" "$server" "$(cat "$own/server/cgroup.procs")"
"$bin" new -n quiet -- sleep 600 >/dev/null; "$bin" new -n greedy >/dev/null
number() { "$bin" ls | sed -n "/  $1\$/,\$ s/^.* b\([0-9][0-9]*\) .*/\1/p" | head -1; }
a=$(number quiet); g=$(number greedy); sleep 1
is "each block has one" "2" "$(ls -d "$own"/block-* | wc -l | tr -d ' ')"
is "with its program" sleep "$(cat "/proc/$(head -1 "$own/block-$a/cgroup.procs")/comm")"
is "and nothing else is with the server" 1 "$(wc -l < "$own/server/cgroup.procs" | tr -d ' ')"
is "what it takes is counted" yes "$([ "$(cat "$own/block-$a/memory.current")" -gt 0 ] && echo yes)"
"$bin" send -b "$g" --enter 'sleep 500 &'; sleep 0.5; is "what a shell starts is in it too" 2 "$(wc -l < "$own/block-$g/cgroup.procs" | tr -d ' ')"
echo 0 > "$own/memory.swap.max" 2>/dev/null; echo 100M > "$own/memory.max"
"$bin" send -b "$g" --enter 'head -c 400000000 /dev/zero | tail; echo over$((1+1))'; "$bin" wait -b "$g" --text over2 --for 30s
is "a program that takes too much ends" 1 "$(grep -c '^oom_kill [1-9]' "$own/block-$g/memory.events")"
is "but not the server" yes "$(lives $server)"; is "nor another block" 1 "$("$bin" ls | grep -c "b$a ")"
echo max > "$own/memory.max"
"$bin" close quiet; sleep 1; is "a group goes with its block" 1 "$(ls -d "$own"/block-* | wc -l | tr -d ' ')"
exit $failed
