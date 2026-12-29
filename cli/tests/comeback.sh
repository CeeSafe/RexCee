#!/bin/sh
# Programs that report how they start again (OSC 7577): cli/tests/comeback.sh, after `ceesafec build` in cli. It takes about a minute.
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee
dir=$(mktemp -d /tmp/rexcee-comeback.XXXXXX); failed=0
export REXCEE_SOCKET=$dir/s REXCEE_CONFIG=$dir/config SHELL=/bin/sh OSC7577_TOKEN=token-of-another-terminal
unset REXCEE_BLOCK
trap '"$bin" server stop >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$3'"; failed=1;; esac; }
lacks() { case "$3" in *"$2"*) echo "FAIL $1: '$2' in '$3'"; failed=1;; *) echo "ok   $1";; esac; }
pid() { "$bin" server status | sed 's/.*"process":\([0-9]*\).*/\1/'; }
gone() { i=0; while kill -0 "$1" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done; }
again() { p=$(pid); "$bin" server stop >/dev/null; gone "$p"; "$bin" ls >/dev/null; }

mkdir "$dir/place"
# tell PID KEYS: a report with the hash that belongs to it.
cat > "$dir/tell" <<'END2'
#!/bin/sh
body="pid=$1:time=$(date +%s):$2"
if command -v sha256sum >/dev/null; then sum=sha256sum; else sum="shasum -a 256"; fi
mac=$(printf '%s:%s' "$body" "${3:-$OSC7577_TOKEN}" | $sum | cut -d' ' -f1)
printf '\033]7577;%s:mac=%s\033\\' "$body" "$mac"
END2
cat > "$dir/prog" <<END2
#!/bin/sh
b() { printf '%s' "\$1" | base64 | tr -d '\n'; }
echo "began in \$PWD with \$1" >> $dir/began
cd $dir/place
$dir/tell \$\$ "argv=\$(b $dir/prog),\$(b "it's; touch $dir/bad \\\$(touch $dir/bad)")\$MORE"
echo ready; read -r line; echo "read \$line"; [ "\$line" = clear ] && $dir/tell \$\$ clear=1
[ "\$line" = wrong ] && $dir/tell \$\$ argv=LXg=
echo then; sleep 70
END2
chmod +x "$dir/tell" "$dir/prog"
start() { "$bin" new -n "$1" -c /tmp >/dev/null; "$bin" send -s "$1" --enter "$2"; "$bin" wait -s "$1" --text "${3:-ready}" --for 8s; sleep 0.5; }

start back "$dir/prog first"
has "a program reports its command" "$dir/prog it's; touch" "$("$bin" resume -s back)"
start env 'echo "[$OSC7577_TOKEN]" ${#OSC7577_TOKEN} over' "43 over"
lacks "a token of another terminal is not passed on" "token-of-another" "$("$bin" capture -s env)"
lacks "clients are not told of the command" "touch" "$("$bin" api state.get)"
start clear "$dir/prog"; "$bin" send -s clear --enter clear; "$bin" wait -s clear --text then --for 5s; sleep 0.5
is "a program takes it back" "" "$("$bin" resume -s clear)"
start wrong "$dir/prog"; "$bin" send -s wrong --enter wrong; "$bin" wait -s wrong --text then --for 5s; sleep 0.5
is "a wrong one takes it away as well" "" "$("$bin" resume -s wrong)"
start other "$dir/tell \$\$ argv=dmlt a-wrong-token-of-22-letters; echo told\$((1+1))" told2
is "without the token nothing counts" "" "$("$bin" resume -s other)"
"$bin" send -s other --enter "$dir/tell 1 argv=dmlt; $dir/tell $$ argv=dmlt; echo more\$((1+1))"; "$bin" wait -s other --text more2 --for 5s; sleep 0.5
is "nor of a program that is not in the block" "" "$("$bin" resume -s other)"
start short "sh -c '$dir/tell \$\$ argv=dmlt; echo in; sleep 1'; echo over\$((1+1))" over2; sleep 4
is "it goes with its program" "" "$("$bin" resume -s short)"
start gone "MORE=:cwd=$(printf '%s' "$dir/gone" | base64 | tr -d '\n') $dir/prog"

rm "$dir/began"; again; "$bin" wait -s back --text "again" --for 8s; sleep 1.5
shown=$("$bin" capture -s back)
has "after a restart the user sees the command" "Enter starts again: $dir/prog 'it'" "$shown"
is "and it does not run by itself" "" "$(cat "$dir/began" 2>/dev/null)"
lacks "a program whose folder is gone is left out" "starts again" "$("$bin" capture -s gone)"
has "it still counts" "$dir/prog it's" "$("$bin" resume -s back)"
again; "$bin" wait -s back --text "again" --for 8s; sleep 1.5
is "after another restart as well" "" "$(cat "$dir/began" 2>/dev/null)"
"$bin" send-key -s back enter; i=0; while [ ! -e "$dir/began" ] && [ $i -lt 80 ]; do sleep 0.1; i=$((i + 1)); done; sleep 1
is "Enter starts it, in its folder, with its words" "began in $(cd "$dir/place" && pwd -P) with it's; touch $dir/bad \$(touch $dir/bad)" "$(cat "$dir/began")"
is "no shell has read them" 1 "$([ -e "$dir/bad" ]; echo $?)"
has "it reports anew" "$dir/prog it's" "$("$bin" resume -s back)"
"$bin" send -s back --enter clear; "$bin" wait -s back --text "read clear" --for 5s; sleep 0.7
is "and can take it back" "" "$("$bin" resume -s back)"

start later "$dir/prog"; again; "$bin" wait -s later --text "again" --for 8s; sleep 1.5
"$bin" send-key -s later ctrl+c; "$bin" send -s later --enter "sleep 5"; sleep 3
is "another program in its place makes it forgotten" "" "$("$bin" resume -s later)"
"$bin" close later; start mine "$dir/prog"
"$bin" resume -s mine --stay -- echo mine; is "the user's own counts more" "echo mine" "$("$bin" resume -s mine)"
"$bin" resume -s mine --clear; is "and --clear takes all away" "" "$("$bin" resume -s mine)"

"$bin" close back; start back "$dir/prog"; rm "$dir/began"
printf 'resume-programs = always\n' > "$dir/config"; "$bin" config reload
again; i=0; while [ ! -e "$dir/began" ] && [ $i -lt 80 ]; do sleep 0.1; i=$((i + 1)); done
has "with always it starts at once" "with it's; touch" "$(cat "$dir/began" 2>/dev/null)"
rm -f "$dir/began"; printf 'resume-programs = never\n' > "$dir/config"; "$bin" config reload
again; sleep 2; is "with never it does not" "" "$(cat "$dir/began" 2>/dev/null)$("$bin" resume -s back)"
start none 'echo "[$OSC7577_TOKEN]" over' "over"
has "and programs get no token" "[] over" "$("$bin" capture -s none)"
exit $failed
