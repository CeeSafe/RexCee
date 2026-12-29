#!/bin/sh
# Whether install.sh installs and updates RexCee, and nothing that is not right. It touches only a folder of its own:
#   deploy/tests/install.sh FOLDER      with SHA256SUMS and the files that it names (deploy/sums.sh)
set -u
files=$(cd "${1:?the folder with SHA256SUMS and the files}" && pwd); script=$(cd "$(dirname "$0")/../.." && pwd)/install.sh
dir=$(mktemp -d "${TMPDIR:-/tmp}/rexcee-it.XXXXXX"); dir=$(cd "$dir" && pwd -P)
trap 'rm -rf "$dir"' EXIT
export HOME="$dir/home" REXCEE_SOCKET="$dir/s" REXCEE_CONFIG="$dir/config" REXCEE_DOWNLOAD_BASE="file://$dir/release"
unset REXCEE_BLOCK REXCEE_VERSION REXCEE_INSTALL XDG_DATA_HOME DISPLAY WAYLAND_DISPLAY
mkdir "$HOME" "$dir/release" "$dir/bin"; cp "$files"/* "$dir/release"
if ! command -v curl >/dev/null; then # a container without one
    printf '#!/bin/sh\nexec cp "${2#file://}" "$4"\n' > "$dir/bin/curl"; chmod +x "$dir/bin/curl"; PATH=$dir/bin:$PATH
fi
failed=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
# As it is meant to be used: through a pipe.
run() { said=$(sh < "$script" 2>&1); status=$?; }
says() { echo "$said" | grep -c "$1"; }
if [ "$(uname -s)" = Darwin ]; then
    mac=yes kind=dmg; export REXCEE_INSTALL="$dir/it's my apps"; there=$REXCEE_INSTALL/RexCee.app/Contents/MacOS/rexcee_app
else mac=no kind=tar.gz there=$HOME/.local/bin/rexcee_app
fi
command=$HOME/.local/bin/rexcee
wanted=$(sed -n "s/.*RexCee-\([0-9.]*\)-.*\.$kind\$/\1/p" "$dir/release/SHA256SUMS" | head -1)

run; is "it installs" "0 yes" "$status $([ -x "$there" ] && echo yes || echo "$said")"
is "and the command works" 1 "$("$command" --version | grep -c "$wanted")"
is "it says that the command is not in the Path" 1 "$(says 'export PATH')"
is "and nothing of an old one" 0 "$(says 'still the old one')"
PATH=$HOME/.local/bin:$PATH; echo old > "$there.mark"; mv "$there.mark" "$there"
run; is "once more updates it" "0 1 0" "$status $(says 'still the old one') $(grep -c '^old' "$there")"
is "and says nothing of the Path" 0 "$(says 'export PATH')"

before=$(cksum < "$there"); cp "$dir/release/SHA256SUMS" "$dir/sums"
for file in "$dir"/release/*."$kind"; do printf x >> "$file"; done
run; is "a file that was changed is not taken" "1 1" "$status $(says 'nothing was installed')"
is "and what was there stays" "$before" "$(cksum < "$there")"
if [ $mac = yes ]; then
    (cd "$dir/release" && shasum -a 256 *.dmg > SHA256SUMS)
    run; is "nor one that macOS does not trust, with a list to match" "1 1" "$status $(says 'does not trust')"
    is "and what was there stays" "$before" "$(cksum < "$there")"
fi
echo > "$dir/release/SHA256SUMS"; run; is "a release without one for here says so" "1 1" "$status $(says 'has no RexCee for')"
rm "$dir/release/SHA256SUMS"; run; is "a release without a list installs nothing" "1 1" "$status $(says 'cannot download')"
rm -rf "$dir/release"; mkdir "$dir/release"; cp "$files"/* "$dir/release"

head -c 3000 "$script" > "$dir/half"; rm -f "$there"; sh "$dir/half" >/dev/null 2>&1
is "half of the script does nothing" no "$([ -e "$there" ] && echo yes || echo no)"
if [ $mac = yes ]; then
    printf '#!/bin/sh\necho mine\n' > "$command"; run
    is "a command of the user's own is left alone" "0 1 mine" "$status $(says 'left alone') $(sh "$command")"
    is "nothing is left beside the app" RexCee.app "$(ls -A "$REXCEE_INSTALL")"
    is "nor an image open" 0 "$(hdiutil info | grep -c "$dir")"
else
    entry=$HOME/.local/share/applications/io.github.ceesafe.rexcee.desktop
    is "without a desktop there is no entry" no "$([ -e "$entry" ] && echo yes || echo no)"
    DISPLAY=:9; export DISPLAY; run; is "with one there is" "0 1" "$status $(grep -c "$HOME/.local/bin/rexcee_app" "$entry")"
    is "the licenses are there" yes "$([ -s "$HOME/.local/share/doc/rexcee/LICENSES.txt" ] && echo yes)"
fi
is "no folder for the work is left" 0 "$(find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'rexcee-install.*' 2>/dev/null | wc -l | tr -d ' ')"
[ $failed = 0 ] && echo "all well"
exit $failed
