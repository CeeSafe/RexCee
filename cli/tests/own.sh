#!/bin/sh
# Commands and reactions of the configuration, with a real server: cli/tests/own.sh, after `ceesafec build` in cli.
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee
dir=$(mktemp -d /tmp/rexcee-own.XXXXXX) || exit 1
export REXCEE_SOCKET=$dir/s REXCEE_CONFIG=$dir/config SHELL=/bin/sh
unset REXCEE_BLOCK
failed=0; hears=
trap '"$bin" server stop --forget >/dev/null 2>&1; [ -n "$hears" ] && kill "$hears" 2>/dev/null; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$(echo "$3" | tail -12)'"; failed=1;; esac; }
sessions() { "$bin" ls --json | tr '{' '\n' | grep -c '"active"'; }

cat > "$dir/config" <<END
shell = /bin/sh
let folder = "$dir"
command tests "Run the Tests"
  let made = call block.split way: "down", focus: false, command: ["sh", "-c", "exit " + (args.code + 1)], keep: true
  let over = call block.wait block: made.block
  say "it ended with " + over.exit
  return last(folder) is last("$dir")
end
command around "Around"
  do around
end
command longer "Longer"
  wait 10m
end
on start
  call session.create name: "from the start"
end
on block-ended
  if event.exit is 9
    call session.create name: "after " + block.label
  end
end
on blocked
  call block.rename name: "waits: " + block.report.message
end
on session-closed
  call session.create name: "again"
end
END
is "the configuration is right" 0 "$("$bin" config check >/dev/null; echo $?)"
"$bin" new -n work -c /tmp >/dev/null; sleep 0.3
has "something is done as the server starts" "from the start" "$("$bin" ls)"
has "keys lists the user's own" "Run the Tests" "$("$bin" keys)"

is "a command waits for a program and answers" "it ended with 5
true" "$("$bin" do -b work tests code=4)"
is "what is refused has its line" "rexcee: line 2: no such session" "$("$bin" do -e 'say 1' 'call window.create session: 999' 2>&1 | tail -1)"
has "one that began nowhere has to say where" "which session?" "$("$bin" do -e 'call window.create focus: false' 2>&1)"
is "a mistake is told before anything is done" "1 $(sessions)" "$("$bin" do -e 'call session.create name: "no"' 'say nobody' >/dev/null 2>&1; echo $?) $(sessions)"
is "what is tried may fail" true "$("$bin" do -e 'let x = try call block.focus block: 999' 'return x is null')"
printf 'for s in (call_ or 1)\nend\n' > "$dir/bad"; is "so is one in a file" 1 "$("$bin" do "$dir/bad" >/dev/null 2>&1; echo $?)"
printf 'let all = call state.get\nlet names = []\nfor s in all.sessions\n  let names = names + [s.label]\nend\nreturn has(names, args.name)\n' > "$dir/steps"
is "a file has steps and is given values" "true false" "$("$bin" do "$dir/steps" name=work) $("$bin" do "$dir/steps" name=none)"
is "and so has the input" 3 "$(echo 'return 1 + 2' | "$bin" do -)"
is "a client's own methods are not for commands" 1 "$("$bin" do -e 'call server.stop' >/dev/null 2>&1; echo $?)"
is "one without an end is ended" 1 "$("$bin" do -e 'while true' 'end' >/dev/null 2>&1; echo $?)"
"$bin" do around >/dev/null 2>&1; sleep 0.5; is "commands that call themselves end" 0 "$("$bin" server status >/dev/null; echo $?)"

"$bin" events --named > "$dir/heard" & hears=$!; sleep 0.4
"$bin" run -s work -n job --label job --no-focus -- sh -c 'sleep 0.4; exit 9' >/dev/null; sleep 1.2
has "a program that ended has something done" "after job" "$("$bin" ls)"
has "and is told by its name" "exit 9" "$(grep block-ended "$dir/heard")"
"$bin" run -s work -n asks --label asks --no-focus -- sh -c 'printf "\033]7501;state=blocked:msg=%s\007" "$(printf "the key" | base64)"; sleep 30' >/dev/null; sleep 1
grep -q '^blocked' "$dir/heard"; is "so is one that is blocked" 0 $?
b=$("$bin" ls | grep asks | grep -o 'b[0-9]*' | head -1); "$bin" report -b "$b" done >/dev/null 2>&1; "$bin" report -b "$b" blocked "the key" >/dev/null 2>&1; sleep 0.8
has "a reaction knows what the program said" "waits: the key" "$("$bin" ls)"

# What else happens: names, titles, programs, sizes, ports, and which is the active one.
told() { i=0; while [ $i -lt 30 ]; do grep -q "$2" "$dir/heard" && break; i=$((i + 1)); sleep 0.2; done; is "$1" 0 "$(grep -q "$2" "$dir/heard"; echo $?)"; }
"$bin" new -n names >/dev/null; "$bin" api session.rename "{\"session\": $("$bin" ls --json | tr '{' '\n' | grep '"label":"names"' | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2), \"name\": \"other\"}" >/dev/null
told "a session has another name" '^session-renamed s[0-9]* other'
c=$("$bin" run -s other -n does --keep-open -- sh -c 'sleep 1; printf "\033]2;my title\007"; sleep 1; exec nc -l 127.0.0.1 24971')
told "another window is the active one" '^window-active s'
told "a program gives a title" "^title .*$c my title"; told "another program is there" "^program .*$c nc"
told "it listens on a port" "^ports .*$c opened \[24971\]"
nc -w 1 127.0.0.1 24971 < /dev/null >/dev/null 2>&1; told "and no longer" "^ports .*$c closed \[24971\]"
"$bin" api block.size "{\"block\": ${c#b}, \"columns\": 91, \"rows\": 33}" >/dev/null; told "a block has another size" "^size .*$c 91x33"
"$bin" api block.rename "{\"block\": ${c#b}, \"name\": \"mine\"}" >/dev/null; told "and another name" "^block-renamed .*$c mine"
"$bin" split -b "$c" >/dev/null; told "another block is the active one" '^block-active s'
told "what a program says is told whole" '^report .*blocked the key'
"$bin" close other

# What feeds itself is left out after a while, and the server goes on.
printf 'shell = /bin/sh\non session-new\n  call session.create name: "more"\nend\n' > "$dir/config"; "$bin" config reload >/dev/null
"$bin" new -n one >/dev/null; sleep 3; n=$(sessions); sleep 1
is "a reaction that feeds itself is stopped" "$n" "$(sessions)"
[ "$n" -lt 45 ]; is "soon" 0 $?
has "the log has its line alone" "the configuration's line 3 went wrong" "$(cat "$dir/s.log")"
printf 'shell = /bin/sh\nif\n' > "$dir/config"; is "a condition is missing" 1 "$("$bin" config check >/dev/null; echo $?)"
exit $failed
