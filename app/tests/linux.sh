#!/bin/sh
# The window on Linux, on a display of its own that nobody sees, with real keys and clicks:
#   app/tests/linux.sh FOLDER       the folder that has rexcee and rexcee_app
# It needs Xvfb, openbox, xdotool, xclip and a font (Debian and Ubuntu: xvfb openbox xdotool xclip fonts-dejavu-core procps).
bin=${1:?the folder that has rexcee and rexcee_app}
dir=$(mktemp -d /tmp/rexcee-window.XXXXXX)
export DISPLAY=:87 REXCEE_SOCKET=$dir/s REXCEE_CONFIG=$dir/config SHELL=/bin/bash LANG=C.UTF-8
unset REXCEE_BLOCK
echo 'theme = light' > "$REXCEE_CONFIG"
failed=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
# One that ended may stay in the list until its parent asks for it.
runs() { case "$(ps -o stat= -p "$1")" in ''|Z*) echo no;; *) echo yes;; esac; }
count() { "$bin/rexcee" ls | grep -c "$1"; }
Xvfb $DISPLAY -screen 0 1200x800x24 >/dev/null 2>&1 & screen=$!
sleep 1; openbox >/dev/null 2>&1 & manager=$!
trap '"$bin/rexcee" server stop >/dev/null 2>&1; kill $app $manager $screen 2>/dev/null; rm -rf "$dir"' EXIT
# In place of what opens a folder.
mkdir "$dir/programs"; printf '#!/bin/sh\necho "$1" > %s/shown\n' "$dir" > "$dir/programs/xdg-open"; chmod +x "$dir/programs/xdg-open"
sleep 1; PATH=$dir/programs:$PATH "$bin/rexcee_app" & app=$!; sleep 3
is "the window opens" yes "$(runs $app)"
window=$(xdotool search --name '^RexCee$' | tail -1)
xdotool windowactivate --sync "$window"; xdotool type --delay 15 'echo $((40+2))-typed'; xdotool key Return; sleep 1
is "a shell runs what is typed" 1 "$("$bin/rexcee" capture --trim | grep -c '^42-typed')"
printf 'echo pasted-ünï' | xclip -selection clipboard; xdotool key ctrl+shift+v; sleep 0.5; xdotool key Return; sleep 1
is "and what is pasted" 1 "$("$bin/rexcee" capture --trim | grep -c '^pasted-ünï')"
printf 'echo waits-$((40+3)) \n\n' | xclip -selection clipboard; xdotool key ctrl+shift+v; sleep 1
is "a line end at the end is not pasted" 0 "$("$bin/rexcee" capture --trim | grep -c '^waits-43')"
xdotool key Return; sleep 1; is "and Return runs it" 1 "$("$bin/rexcee" capture --trim | grep -c '^waits-43')"
# From the first line on, wherever the frame of the window puts it.
eval "$(xdotool getwindowgeometry --shell "$window")"
xdotool mousemove $((X + 240)) $((Y + 30)) mousedown 1; sleep 0.1; xdotool mousemove $((X + 400)) $((Y + 70)); sleep 0.1
xdotool mousemove $((X + 500)) $((Y + 95)); sleep 0.1; xdotool mouseup 1; sleep 0.3; xdotool key ctrl+shift+c; sleep 0.5
is "the mouse selects, and it is copied" yes "$(timeout 2 xclip -o -selection clipboard | grep -q '42-typed' && echo yes)"
xdotool key ctrl+shift+d; sleep 1; is "a key splits" 2 "$(count ' b[0-9]')"
xdotool key ctrl+shift+p; sleep 0.5; xdotool type --delay 15 'new session'; sleep 0.5; xdotool key Return; sleep 1
is "the palette makes a session" 2 "$(count '^s')"
"$bin/rexcee" do window-new; sleep 1; is "the command line asks the window" 4 "$(count ' b[0-9]')"
# Two commands begin with it: to the right comes first, down second.
last() { "$bin/rexcee" ls --json | tr -d ' \n' | grep -o '"direction":"[a-z]*"' | tail -1 | cut -d'"' -f4; }
pick() { xdotool key ctrl+shift+p; sleep 0.5; xdotool type --delay 15 'split'; sleep 0.5; xdotool key "$@"; sleep 1; }
pick ctrl+j Return; is "Ctrl+J goes down in a list" vertical "$(last)"
"$bin/rexcee" do window-new; sleep 1; pick ctrl+j ctrl+k Return; is "and Ctrl+K up again" horizontal "$(last)"
# More than the Ui holds of a pasted text.
printf 'stty raw -echo; printf "\\033[?2004h"; head -c 600012 | wc -c > %s/long; stty sane\n' "$dir" > "$dir/eats"
xdotool type --delay 15 "bash $dir/eats"; xdotool key Return; sleep 1
head -c 600000 /dev/zero | tr '\0' x | xclip -selection clipboard; xdotool key ctrl+shift+v
i=0; while [ ! -s "$dir/long" ] && [ $i -lt 40 ]; do sleep 0.25; i=$((i + 1)); done
is "a long text is pasted whole" 600012 "$(tr -d ' ' < "$dir/long")"
# A key by its place, on the keyboard of France too, where the key right of Tab types an a. 24 is that key's number in X11.
echo 'key ctrl-alt-[KeyQ] = window-new' >> "$REXCEE_CONFIG"; "$bin/rexcee" config reload >/dev/null; sleep 1; had=$(count ' b[0-9]')
xdotool key ctrl+alt+24; sleep 1; is "a key by its place" $((had + 1)) "$(count ' b[0-9]')"
setxkbmap fr; sleep 2; xdotool key ctrl+alt+24; sleep 1; is "is the same one in another layout" $((had + 2)) "$(count ' b[0-9]')"
xdotool key ctrl+alt+38; sleep 1; is "and that which types a q now is not" $((had + 2)) "$(count ' b[0-9]')"
setxkbmap us; sleep 2; xdotool key ctrl+alt+24; sleep 1; is "and it is again when the layout is" $((had + 3)) "$(count ' b[0-9]')"
"$bin/rexcee" do config-folder; sleep 1; is "the folder of the configuration is shown" "$dir" "$(cat "$dir/shown")"
xdotool key alt+F4; sleep 2; is "the window closes" no "$(runs $app)"
is "its sessions stay" 2 "$(count '^s')"
"$bin/rexcee_app" & app=$!; sleep 3; is "it opens again" yes "$(runs $app)"
exit $failed
