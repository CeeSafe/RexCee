#!/bin/sh
# Drives a real server on a socket of its own: cli/tests/live.sh, after `ceesafec build` in cli.
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee
dir=$(mktemp -d /tmp/rexcee-live.XXXXXX)
export REXCEE_SOCKET=$dir/s REXCEE_CONFIG=$dir/config SHELL=/bin/sh
unset REXCEE_BLOCK
failed=0
trap '"$bin" server stop >/dev/null 2>&1; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$3'"; failed=1;; esac; }

"$bin" server status >/dev/null 2>&1; is "no server yet" 1 $?
session=$("$bin" new -n work -c /tmp); has "a session is made" s "$session"
"$bin" send --enter 'echo $((40+2)) $REXCEE_BLOCK $TERM_PROGRAM'; sleep 0.5
has "a shell runs what is typed" "42 1 RexCee" "$("$bin" capture --trim)"
before=$("$bin" ls)
for line in "new -s one" "new --sessoin one" "run -z ls" "split --foo" "resume -q x"; do
    set -- $line; said=$("$bin" "$@" 2>&1); is "an unknown option starts nothing: $line" "1 1" "$? $(echo "$said" | grep -c "there is no option $2 here")"
done
is "and all is as before" "$before" "$("$bin" ls)"
"$bin" run --wait -- sh -c 'exit 7'; is "the status comes through" 7 $?
"$bin" run --wait -- true; is "a quick program is not missed" 0 $?
"$bin" run --wait -- sh -c 'kill -9 $$'; is "so does a signal" 137 $?
kept=$("$bin" split --keep-open --label kept -- printf '%s|' "it's" 'a  b' '$HOME'); sleep 0.4
"$bin" run --wait -- sh -c '[ "$1" = -s ]' x -s; is "options of the program are its own" 0 $?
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
"$bin" capture -b "" >/dev/null 2>&1; is "nothing is called by no name" 1 $?
"$bin" capture -b nothing >/dev/null 2>&1; is "a wrong name is an error" 1 $?
"$bin" server run >/dev/null 2>&1; is "no second server" 1 $?
"$bin" new -n daily -c /tmp >/dev/null; sleep 0.3
late=$("$bin" run -s daily -n late --no-focus --keep-open -- sh -c 'sleep 0.5; echo rea''dy; sleep 30')
"$bin" wait -b "$late" --text ready --for 5s; is "a text is waited for" 0 $?
"$bin" wait -b "$late" --text never --for 300ms; is "but not for ever" 124 $?
"$bin" wait -b "$late" --quiet 300ms --for 5s; is "quiet is waited for" 0 $?
"$bin" close "$late" --undoable
case "$("$bin" ls)" in *"$late "*) is "it is closed" gone there;; *) is "it is closed" 0 0;; esac
is "undo brings it back" "$late" "$("$bin" undo)"
has "with what it wrote" ready "$("$bin" capture -b "$late")"
"$bin" undo >/dev/null 2>&1; is "there is no more to undo" 1 $?
over=$("$bin" float -b daily --area 10,10,50,50 -- cat); sleep 0.1; has "a block floats" "(floating)" "$("$bin" ls)"
"$bin" float -b "$over" --this; case "$("$bin" ls)" in *floating*) is "it is put back" back floating;; *) is "it is put back" 0 0;; esac
rang=$("$bin" run -s daily -n rang --no-focus --keep-open -- sh -c 'sleep 2; printf "\a"; sleep 30')
"$bin" wait -b "$rang" --quiet 2500ms --for 6s; has "a bell out of sight is told" "(wants you)" "$("$bin" ls)"
"$bin" notify -b "$rang" -t Hello there; is "a notice is taken" 0 $?
apart=$("$bin" run -s daily -n moves --no-focus --keep-open -- sh -c 'echo first; echo second; printf third; sleep 30'); sleep 0.3
"$bin" api block.clear "{\"block\":${apart#b}}" >/dev/null; is "cleared but for the last row" third "$("$bin" capture -b "$apart" --trim)"
beside=$("$bin" split -b "$apart" --no-focus -- cat)
"$bin" api block.apart "{\"block\":${beside#b}}" >/dev/null; is "a block gets its own window" 0 $?
"$bin" api block.apart "{\"block\":${beside#b}}" >/dev/null 2>&1; is "but one alone has it" 1 $?
"$bin" do nothing >/dev/null 2>&1; is "no window does anything" 1 $?
"$bin" run -s daily -n vars --no-focus --keep-open --env GREET='a b' --env FAR_AWAY=1 --wait -- sh -c 'echo "[$GREET$FAR_AWAY]"' >/dev/null
has "variables are handed on" "[a b1]" "$("$bin" capture -w vars --trim)"
"$bin" run -s daily --env REXCEE_BLOCK=9 -- true >/dev/null 2>&1; is "but not who a block is" 1 $?
"$bin" run -s daily -n bare --no-focus --keep-open --shell none --wait -- sh -c 'exit 5' >/dev/null; is "a program needs no shell" 5 $?
# Shells with a setup of their own, in a home folder of the test's.
mkdir "$dir/own"; echo 'export MINE=rc' > "$dir/own/.zshrc"; echo 'export MINE=rc' > "$dir/own/.bashrc"; echo 'case $- in *i*) . "$HOME/.bashrc";; esac' > "$dir/own/.bash_profile"
for one in zsh bash; do
    [ -x "/bin/$one" ] || continue
    told() { "$bin" run -s daily --no-focus --keep-open --shell "/bin/$one" --env "HOME=$dir/own" "$@" -- sh -c 'echo "has=$MINE."; read x'; }
    b=$(told); "$bin" wait -b "$b" --text "has=." --for 5s; is "$one leaves its setup" 0 $?; "$bin" close "$b"
    b=$(told --interactive); "$bin" wait -b "$b" --text "has=rc." --for 5s; is "or reads it when asked" 0 $?
    "$bin" send -b "$b" --enter x; "$bin" wait "$b" --for 5s; is "and the program has the terminal" 0 $?; "$bin" close "$b"
done
"$bin" run -s daily --shell none --interactive -- true >/dev/null 2>&1; is "without a shell there is no setup" 1 $?
"$bin" run -s daily --shell none -- no-such-program >/dev/null 2>&1; is "one that is not there is an error" 1 $?
"$bin" run -s daily -n red --no-focus --keep-open --wait -- printf '\033[31mred\033[0m <plain>' >/dev/null
has "a capture has colours" "$(printf '\033')[0;38;5;1mred" "$("$bin" capture -w red --format ansi)"
has "or is a page" ">red</span> &lt;plain&gt;" "$("$bin" capture -w red --format html)"
"$bin" place red first; has "a window goes to the first place" "place      1" "$("$bin" inspect red)"
is "which counts in its session" red "$("$bin" capture -s daily -w 1 --trim | cut -c1-3)"
"$bin" place red --in work; has "and to another session" "red" "$("$bin" ls | sed -n '/work/,/daily/p')"
"$bin" place red 0 >/dev/null 2>&1; is "there is no place 0" 1 $?
{ sleep 0.6; "$bin" close red; } & "$bin" wait red --for 5s; is "a window's end is waited for" 0 $?
"$bin" new -n brief -- sleep 1 >/dev/null; "$bin" wait brief --for 5s; is "so is a session's" 0 $?
"$bin" wait daily --for 200ms; is "but not for ever" 124 $?
steps='[{"method":"session.create","params":{"name":"steps","folder":"/tmp","command":["cat"]}},{"method":"block.split","params":{"block":"$1.block","folder":"/tmp","command":["cat"]}},{"method":"window.rename","params":{"window":"$2.window","name":"made"}}]'
echo "$steps" | "$bin" api - >/dev/null; is "steps are done in one call" 0 $?
has "each with what the others made" '"label":"made"' "$("$bin" ls --json)"
"$bin" close steps
is "the first that is wrong ends them" "[{}]" "$(echo '[{"method":"config.reload"},{"method":"nothing"},{"method":"config.reload"}]' | "$bin" api - 2>/dev/null)"
"$bin" open https://example.com >/dev/null 2>&1; is "no window opens anything" 1 $?
"$bin" open no-such-file >/dev/null 2>&1; is "nor what is nothing" 1 $?
has "the log has what was started" "started" "$("$bin" server log --lines 500)"
is "each line with its time" 1 "$("$bin" server log --lines 1 | grep -c "^$(date -u +%Y-%m-%d) [0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z ")"
case "$("$bin" server log)" in *GREET*|*example*) is "but nothing of what it was" 0 1;; *) echo "ok   but nothing of what it was";; esac
is "JSON answers" "{\"block\":${over#b}}" "$("$bin" focus -b "$over" --json)"
"$bin" config check >/dev/null; is "no file is no mistake" 0 $?
is "a file is written" "$dir/config" "$("$bin" config init)"
"$bin" config check >/dev/null; is "which is right" 0 $?
"$bin" config init >/dev/null 2>&1; is "and is not written over" 1 $?
# Another shell than the first, which is sh.
another=$(command -v zsh || command -v bash)
printf 'shell = %s\nkey x = find\n' "$another" > "$dir/config"
has "the themes have names" "* RexCee Dark" "$("$bin" themes)"
has "a mistake is told with its line" "config:2:" "$("$bin" config check)"
"$bin" config reload 2>/dev/null; is "and when it is read again" 1 $?
printf 'shell = %s\n' "$another" > "$dir/config"; "$bin" config reload; is "it is read again" 0 $?
other=$("$bin" run -s daily --no-focus); "$bin" send -b "$other" --enter 'echo another${ZSH_VERSION:+-shell}${BASH_VERSION:+-shell}'
"$bin" wait -b "$other" --text another-shell --for 10s; is "a new block has the shell" 0 $?
has "completion knows the blocks" "$other" "$("$bin" complete-words "=" close)"
has "and the words" "--undoable" "$("$bin" complete-words "=--" close)"
if [ "$(uname)" = Darwin ]; then
  mkdir -p "$dir/Library"; HOME=$dir "$bin" server install >/dev/null
  plutil -lint -s "$dir/Library/LaunchAgents/"*.plist; is "launchd can read the login file" 0 $?
  has "it is taken away again" "no longer" "$(HOME=$dir "$bin" server uninstall)"
fi
# Another computer, played by another socket: what is given to ssh last is run by a shell, as sshd does.
cat > "$dir/ssh" <<'END'
#!/bin/sh
for last; do :; done
case "$last" in *nothing*) echo "not found" >&2; exit 127;; esac
echo "Welcome, says a login script"
REXCEE_SOCKET=$FAR exec sh -c "$last"
END
chmod +x "$dir/ssh"; export REXCEE_SSH=$dir/ssh FAR=$dir/far
printf 'shell = /bin/sh\nhost far = me@far %s\nhost none = me@far nothing\n' "$bin" > "$dir/config"
"$bin" -H far new -n there >/dev/null; sleep 0.3
has "a host has its own sessions" there "$("$bin" --host far ls)"
case "$("$bin" ls)" in *there*) is "and they are not here" no yes;; *) echo "ok   and they are not here";; esac
REXCEE_BLOCK=1 "$bin" -H far send --enter 'echo $((6*7)) over there'; "$bin" -H far wait --text "42 over there" --for 5s; is "what is typed goes there" 0 $?
"$bin" -H far run --wait -- sh -c 'exit 9'; is "a status comes from there" 9 $?
"$bin" -H far run -n much --wait --keep-open --no-focus -- sh -c 'i=0; while [ $i -lt 20000 ]; do echo line$i; i=$((i+1)); done' >/dev/null
is "much output comes whole" line19999 "$("$bin" -H far capture -b much --trim | tail -1)"
"$bin" -H none ls >/dev/null 2>&1; is "one without rexcee is an error" 1 $?
"$bin" -H unknown ls >/dev/null 2>&1; is "so is one that is not known" 1 $?
"$bin" -H far keys >/dev/null 2>&1; is "and what is for this computer only" 1 $?
"$bin" cp a b >/dev/null 2>&1; is "a copy needs a host" 1 $?
"$bin" -H far server stop >/dev/null

# What can be asked is told, all of it: the names here are those that the server's source answers to, but for the ones above its list.
src=$(dirname "$0")/../../server/src/methods.cee
known=$({ grep -oE '^ +"[a-z]+\.[a-z]+" =>' "$src"; echo '"block.bring" =>'; } | tr -d ' "=>' | sort -u | tr '\n' ' ')
is "all methods are told" "$known" "$("$bin" methods --json | tr '{' '\n' | sed -n 's/.*"method":"\([a-z.]*\)".*/\1/p' | sort -u | tr '\n' ' ')"
has "one with what it takes" "block (number), text (text)" "$("$bin" methods block.write)"
is "and those of a kind" 0 "$("$bin" methods window | grep -vc '^window\.')"
"$bin" methods nothing >/dev/null 2>&1; is "one that there is not is an error" 1 $?

# The computers of the configuration are changed from here.
cp "$dir/config" "$dir/config.was"
printf 'ssh-agent-for = far none\nquick-host = far\n# mine\n' >> "$dir/config"
"$bin" hosts add attic me@attic --program /opt/rexcee; is "a computer is added" "attic  me@attic  /opt/rexcee" "$("$bin" hosts | grep attic)"
"$bin" hosts add attic me@other 2>/dev/null; is "not twice" 1 $?
"$bin" hosts add cellar 2>/dev/null; is "nor without an address" 1 $?
"$bin" hosts change attic me@roof --rename roof; is "it is changed" "roof  me@roof  /opt/rexcee" "$("$bin" hosts | grep roof)"
"$bin" hosts change roof 2>/dev/null; is "not without a change" 1 $?
"$bin" hosts change roof --rename far 2>/dev/null; is "nor to a name that is taken" 1 $?
"$bin" hosts change far --rename away; is "what names it goes along" "ssh-agent-for = away none quick-host = away" "$(grep -E '^(ssh-agent-for|quick-host)' "$dir/config" | tr '\n' ' ' | sed 's/ $//')"
is "one that answers is told" "away  reachable  version" "$("$bin" hosts check away | sed 's/ [0-9.]*$//')"
is "and one without rexcee" "none  no rexcee  not found 1" "$("$bin" hosts check none | head -1) $("$bin" hosts check >/dev/null; echo $?)"
"$bin" hosts remove away; is "one that is removed leaves no leave behind" "ssh-agent-for = none" "$(grep -E '^(ssh-agent-for|quick-host|host away)' "$dir/config")"
"$bin" hosts remove away 2>/dev/null; is "nor is it removed twice" 1 $?
is "the user's own lines stay" 1 "$(grep -c '^# mine' "$dir/config")"
mv "$dir/config.was" "$dir/config"
has "completion for nushell" external.completer "$("$bin" completion nushell)"
"$bin" close daily
pid=$("$bin" server status | sed 's/.*"process":\([0-9]*\).*/\1/')
sleep 1; echo "     processor time after a second of rest: $(ps -o time= -p "$pid"), memory $(ps -o rss= -p "$pid") KB"
"$bin" close work; is "nothing is left" "" "$("$bin" ls)"
# What programs say of their state.
"$bin" new -n tasks >/dev/null; busy=$("$bin" run -s tasks -n busy --no-focus -- sh -c 'printf "\033]7501;state=working:app=brew:progress=40:msg=SW5zdGFsbGluZyB1cGRhdGVz\033\\"; read x; printf "\033]7501;state=blocked:kind=auth\007"; read x; printf "\033]7501;state=done\007"; exec cat')
says() { "$bin" activity | grep "^$1 " | sed 's/  */ /g'; }
"$bin" wait -b "$busy" --state working --for 5s; is "a program tells that it works" "$busy working brew Installing updates 40%" "$(says "$busy")"
"$bin" send -b "$busy" --enter go; "$bin" wait -b "$busy" --state blocked --for 5s; is "and that it waits" 0 $?
is "for a login" 1 "$(says "$busy" | grep -c 'Waits for a login')"
"$bin" wait -b "$busy" --state error --for 300ms; is "a state that does not come is late" 124 $?
"$bin" mute "$busy"; is "a muted window is not in the list" "" "$(says "$busy")"
"$bin" mute "$busy" --off
"$bin" send -b "$busy" --enter go; "$bin" wait -b "$busy" --state done --for 5s; is "what is done" 0 $?
"$bin" mark -b "$busy" --read; sleep 0.6; is "goes once it is read" "" "$(says "$busy")"
"$bin" mark -b "$busy"; is "a block is marked as unread" 1 "$("$bin" ls | grep -c "$busy .*unread")"
"$bin" report -b "$busy" working "By hand" --progress 7; "$bin" wait -b "$busy" --state working --for 5s
is "the command line tells it too" "$busy working cat By hand 7%" "$(says "$busy")"
"$bin" report -b "$busy" blocked --id a/b --app deploy; "$bin" wait -b "$busy" --state blocked --for 5s; is "one of several that waits comes first" "$busy blocked deploy Waits for you" "$(says "$busy")"
"$bin" report -b "$busy" clear; sleep 0.6; is "all are cleared" "" "$(says "$busy")"
"$bin" report -b "$busy" working "$(printf 'two\nlines')" 2>/dev/null; is "a message is one line" 1 $?
asks=$("$bin" run -s tasks -n asks --no-focus --keep-open -- sh -c 'stty raw -echo; printf "\033]7501;?\033\\"; dd bs=1 count=20 2>/dev/null | od -c | head -2; stty sane'); "$bin" wait -b "$asks" --text "7   5   0   1   ;   ?" --for 5s; is "a program that asks is answered" 0 $?
"$bin" close tasks
"$bin" server stop >/dev/null; sleep 0.3
kill -0 "$pid" 2>/dev/null; is "the server ended" 1 $?
exit $failed
