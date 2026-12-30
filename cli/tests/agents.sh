#!/bin/sh
# What coding agents are told, in a home folder of its own, with programs that play the agents: cli/tests/agents.sh, after
# `ceesafec build` in cli.
bin=$(cd "$(dirname "$0")/.." && pwd)/out/rexcee
dir=$(mktemp -d /tmp/rexcee-agents.XXXXXX) || exit 1; failed=0
export HOME=$dir/home REXCEE_SOCKET=$dir/s REXCEE_CONFIG=$dir/config SHELL=/bin/sh
unset REXCEE_BLOCK CLAUDE_CONFIG_DIR CODEX_HOME XDG_CONFIG_HOME
trap '"$bin" server stop --forget >/dev/null 2>&1; sleep 0.3; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
has() { case "$3" in *"$2"*) echo "ok   $1";; *) echo "FAIL $1: no '$2' in '$3'"; failed=1;; esac; }
mode() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"; }
agents() { "$bin" agents "$@" 2>&1; }

mkdir "$HOME"; shared=$HOME/.agents/skills/rexcee/SKILL.md; own=$HOME/.claude/skills/rexcee/SKILL.md; set=$HOME/.claude/settings.json
agents install >/dev/null; is "without an agent the guide is where most look" "0 yes" "$? $([ -f "$shared" ] && echo yes)"
agents remove >/dev/null; is "and goes again, with its folder" "" "$(ls "$HOME/.agents/skills")"
mkdir -p "$HOME/.claude" "$HOME/.codex" "$HOME/dots"
printf '{\n  "model": "x",\n  "hooks": {"SessionStart": [{"hooks": [{"type": "command", "command": "theirs"}]}]}\n}\n' > "$HOME/dots/set.json"
chmod 600 "$HOME/dots/set.json"; ln -s ../dots/set.json "$set"; before=$(tr -d ' \n' < "$set")
agents install --dry-run >/dev/null; is "--dry-run changes nothing" "$before" "$([ -e "$own" ] || tr -d ' \n' < "$set")"
said=$(agents install); is "it installs" 0 $?
has "Codex wants to be asked" "/hooks" "$said"
has "both have the guide" "rexcee guide" "$(cat "$own")$(cat "$shared")"
has "the hook is there" "agents hello claude" "$(cat "$set")"; has "beside the user's" '"theirs"' "$(cat "$set")"
is "the file is still a link, with its rights" "yes 600" "$([ -L "$set" ] && echo yes) $(mode "$HOME/dots/set.json")"
is "nothing is left beside it" "set.json" "$(ls "$HOME/dots")"
sum=$(cat "$set" "$own" "$shared" "$HOME/.codex/hooks.json" | cksum); agents install >/dev/null
is "once more changes nothing" "$sum" "$(cat "$set" "$own" "$shared" "$HOME/.codex/hooks.json" | cksum)"
is "all is current" 4 "$(agents status --agent claude --agent codex --json | tr '}' '\n' | grep -c '"current"')"
echo more >> "$own"; has "an edited one is told" "outdated" "$(agents status --agent claude)"
agents install >/dev/null; has "and made anew" "guide current" "$(agents status --agent claude)"
is "none names its session unless asked" 0 "$(agents status | grep -c names)"
agents install --agent claude --name-sessions on >/dev/null; has "one that is to" "claude --name-sessions on || true" "$(cat "$set")"
is "the others do not" 1 "$(agents status | grep -c names)"
agents install >/dev/null; is "once more each keeps its choice" "1 0" "$(agents status | grep -c names) $(grep -c name-sessions "$HOME/.codex/hooks.json")"
is "which is current" 4 "$(agents status --agent claude --agent codex --json | tr '}' '\n' | grep -c '"current"')"
agents remove --agent codex >/dev/null; agents install >/dev/null; is "a new one does as the others" 1 "$(grep -c name-sessions "$HOME/.codex/hooks.json")"
agents install --agent opencode --name-sessions off >/dev/null; agents install >/dev/null
is "those that share a file agree on it" 4 "$(agents status --agent claude --agent codex --json | tr '}' '\n' | grep -c '"current"')"
is "it is for install" 1 "$(agents status --name-sessions on >/dev/null; echo $?)"

# Programs that play the agents: each runs its hook as the real one does, with what that is given.
mkdir "$dir/bin"
cat > "$dir/bin/claude" <<END2
#!/bin/sh
[ "\$1" = --resume ] && { echo "back with \$2"; sleep 60; exit; }
line=\$(sed -n 's/.*"command": "\(test.*claude.*|| true\)".*/\1/p' "$set")
printf '{"session_id":"00893aaf-19fa-41d2-8238-13269b9b3ca0","source":"startup"}' | sh -c "\$line"
echo "status \$?"; sleep \${1:-60}
END2
printf '#!/bin/sh\nclaude 1\necho script; sleep 60\n' > "$dir/bin/script"
chmod +x "$dir/bin/claude" "$dir/bin/script"
# A login shell makes its PATH anew. The real ones must not be started here.
printf 'PATH=%s:$PATH\n' "$dir/bin" > "$HOME/.profile"
b=$("$bin" new); "$bin" send -b "$b" --enter claude; "$bin" wait -b "$b" --text "status 0" --for 8s
said=$("$bin" capture -b "$b" | tr -d '\n'); has "it is asked to name the session" "after your task" "$said"
line=$(echo "$said" | sed "s/.*\(rename s[0-9]*\) .*/\1/"); "$bin" $line "my task" >/dev/null; has "with words that do it" "my task" "$("$bin" ls)"
"$bin" close "$b" >/dev/null
"$bin" new -n one >/dev/null; "$bin" send -s one --enter claude; "$bin" wait -s one --text "status 0" --for 8s; sleep 0.5
is "one with a name is left" 0 "$("$bin" capture -s one | grep -c "after your task")"
has "a session is told of its block" "runs in RexCee, in block " "$("$bin" capture -s one | tr -d '\n')"
is "and can come back" "claude --resume 00893aaf-19fa-41d2-8238-13269b9b3ca0" "$("$bin" resume -s one)"
"$bin" new -n two >/dev/null; "$bin" resume -s two --stay -- echo mine; "$bin" send -s two --enter claude; "$bin" wait -s two --text "status 0" --for 8s
is "what the user gave stays" "echo mine" "$("$bin" resume -s two)"
"$bin" new -n three >/dev/null; "$bin" send -s three --enter "claude 1; echo over\$((1+1))"; "$bin" wait -s three --text over2 --for 8s; sleep 2
is "it goes when the agent ends" "" "$("$bin" resume -s three)"
is "outside of RexCee nothing is said" "0" "$(echo '{}' | "$bin" agents hello claude; echo $?)"
p=$("$bin" server status | sed 's/.*"process":\([0-9]*\).*/\1/'); "$bin" server stop >/dev/null; while kill -0 "$p" 2>/dev/null; do sleep 0.1; done
"$bin" ls >/dev/null; "$bin" wait -s one --text "claude --resume" --for 8s; sleep 0.5; "$bin" send-key -s one enter; "$bin" wait -s one --text "back with 00893aaf" --for 8s
is "after a restart Enter brings the session back" 0 $?

agents remove >/dev/null; is "all goes again" "$before" "$(tr -d ' \n' < "$set")"
is "the other files too" "" "$(ls "$own" "$shared" "$HOME/.codex/hooks.json" 2>/dev/null)"
mkdir -p "$(dirname "$own")"; echo mine > "$own"; agents install --agent claude >/dev/null
is "another's guide stays" "1 mine" "$? $(cat "$own")"
agents remove >/dev/null; is "also when ours are removed" mine "$(cat "$own")"
agents install --agent claude --force >/dev/null; has "but with --force" "rexcee guide" "$(cat "$own")"
echo '{ // a remark' > "$HOME/dots/set.json"; agents install --agent claude >/dev/null
is "a file that is not understood stays" "1 { // a remark" "$? $(cat "$set")"
mkdir -p "$dir/work/.git" "$dir/work/in"; (cd "$dir/work/in" && agents install --project >/dev/null)
is "a project has it for all" "2" "$(ls "$dir/work/.claude/skills/rexcee/SKILL.md" "$dir/work/.agents/skills/rexcee/SKILL.md" | wc -l | tr -d ' ')"
is "without a folder of this computer" "" "$(grep -r "$bin" "$dir/work")"
exit $failed
