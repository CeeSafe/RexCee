#!/bin/sh
# Whether RexCee.app replaces itself by a newer one, and by nothing else. It makes older copies of the app that was built last, in a
# temporary folder, signs them with the Developer ID in the keychain, and gives them a released, notarized image:
#   cd pack && ceesafec build && out/rexcee_pack; deploy/macos/updates.sh deploy/out/RexCee-VERSION-macos-arm64.dmg
set -u
root=$(cd "$(dirname "$0")/../.." && pwd); built=$root/pack/out/RexCee.app
[ -f "${1:-}" ] && [ -d "$built" ] || { echo "updates.sh IMAGE, after a build of pack" >&2; exit 2; }
image=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
identity=${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk '/"Developer ID Application:/ { print $2; exit }')}
[ -n "$identity" ] || { echo "there is no Developer ID Application certificate" >&2; exit 2; }
dir=$(mktemp -d "${TMPDIR:-/tmp}/rexcee-updates.XXXXXX") || exit 1
export REXCEE_SOCKET=$dir/s REXCEE_CONFIG=$dir/config; unset REXCEE_BLOCK
failed=0; app=$dir/RexCee.app; bin=$app/Contents/MacOS/rexcee; stage=$dir/.RexCee-update
trap '"$bin" server stop --forget >/dev/null 2>&1; hdiutil detach -quiet -force "$dir/other" 2>/dev/null; rm -rf "$dir"' EXIT
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: wanted '$2', got '$3'"; failed=1; fi; }
version() { plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist"; }
# older VERSION SIGNER: puts a copy there that says it is of that version.
older() {
    rm -rf "$app"; ditto "$built" "$app"
    plutil -replace CFBundleShortVersionString -string "$1" "$app/Contents/Info.plist"
    codesign --force --options runtime --sign "$2" "$app/Contents/MacOS/rexcee" 2>/dev/null
    codesign --force --options runtime --sign "$2" "$app" 2>/dev/null || echo "cannot sign" >&2
}
install() { said=$("$bin" updates --install --from "$1" 2>&1); status=$?; }

older 0.0.1 "$identity"; install "$image"
new=$(version); is "a newer one takes its place" "0 yes" "$status $([ "$new" != 0.0.1 ] && echo yes || echo "$said")"
codesign --verify --strict --deep "$app"; is "whole" 0 $?
is "and nothing is left over" no "$([ -e "$stage" ] && echo yes || echo no)"

older 99.0.0 "$identity"; install "$image"; is "an older one does not" "1 99.0.0" "$status $(version)"
older 0.0.1 -; install "$image"; is "one built at home is not replaced" "1 0.0.1" "$status $(version)"

older 0.0.1 "$identity"
mkdir "$dir/in"; ditto "$built" "$dir/in/RexCee.app"
hdiutil create -quiet -volname RexCee -srcfolder "$dir/in" -fs HFS+ -format UDZO "$dir/plain.dmg"
install "$dir/plain.dmg"; is "an image without a signature is not opened" "1 0.0.1 1" "$status $(version) $(echo "$said" | grep -c 'not opened')"
cp "$dir/plain.dmg" "$dir/own.dmg"; codesign --force --sign "$identity" "$dir/own.dmg" 2>/dev/null
install "$dir/own.dmg"; is "nor one that Apple has not seen" "1 0.0.1 1" "$status $(version) $(echo "$said" | grep -c 'not opened')"
cp "$image" "$dir/bent.dmg"; printf 'x' | dd of="$dir/bent.dmg" bs=1 seek=500000 conv=notrunc 2>/dev/null
install "$dir/bent.dmg"; is "nor one that was changed" "1 0.0.1" "$status $(version)"
is "and nothing is left over" no "$([ -e "$stage" ] && echo yes || echo no)"

# One that waits, as the window leaves it, takes its place when a server starts and none runs.
wait_for() {
    mkdir -m 700 "$stage"; hdiutil attach -quiet -nobrowse -readonly -mountpoint "$dir/other" "$image"
    ditto "$dir/other/RexCee.app" "$stage/RexCee.app"; hdiutil detach -quiet "$dir/other"; printf %s "$new" > "$stage/ready"
}
mkdir "$dir/other"; wait_for
"$bin" ls >/dev/null; is "one that waits is left without the setting" 0.0.1 "$(version)"
echo 'install-updates = on' > "$dir/config"
"$bin" ls >/dev/null; is "nor does it come while a server runs" 0.0.1 "$(version)"
"$bin" server stop >/dev/null; sleep 0.5; "$bin" new -n work >/dev/null; is "a server that starts brings it" "$new" "$(version)"
is "and runs" 1 "$("$bin" ls | grep -c work)"
"$bin" server stop --forget >/dev/null; sleep 0.5
older 0.0.1 "$identity"; wait_for; echo more >> "$stage/RexCee.app/Contents/Info.plist"
"$bin" ls >/dev/null; is "one that was changed while it waited does not" "0.0.1 no" "$(version) $([ -e "$stage" ] && echo yes || echo no)"
[ $failed = 0 ] && echo "all well"
exit $failed
