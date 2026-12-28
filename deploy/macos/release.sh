#!/bin/sh
# Makes the disk image of RexCee for other Macs. See ../README.md.
#   deploy/macos/release.sh [--local]
set -eu
root=$(cd "$(dirname "$0")/../.." && pwd); out=$root/deploy/out; app=$root/pack/out/RexCee.app
local=no
case "${1:-}" in "") ;; --local) local=yes;; *) echo "release.sh [--local]" >&2; exit 2;; esac
say() { printf '\n== %s\n' "$1"; }
stop() { echo "release.sh: $1" >&2; exit 1; }

identity=${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk '/"Developer ID Application:/ { print $2; exit }')}
[ -n "$identity" ] || stop "there is no Developer ID Application certificate in the keychain"
if [ $local = no ]; then
    folder=$HOME/.appstoreconnect
    if [ -z "${ASC_KEY:-}" ]; then
        set -- "$folder"/private_keys/AuthKey_*.p8
        [ $# = 1 ] && [ -f "$1" ] || stop "ASC_KEY is to name the key: there is not just one in $folder/private_keys"
        ASC_KEY=$1
    fi
    [ -f "$ASC_KEY" ] || stop "$ASC_KEY is not there"
    key=$(basename "$ASC_KEY" .p8); key=${key#AuthKey_}
    issuer=${ASC_ISSUER:-$(tr -d '[:space:]' < "$folder/issuer-id.txt" 2>/dev/null || true)}
    [ -n "$issuer" ] || stop "ASC_ISSUER is to be the issuer's ID"
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/rexcee-release.XXXXXX"); trap 'rm -rf "$work"' EXIT

# Sends a file to Apple and waits for the answer. notarytool succeeds when the answer is no, too.
notarize() {
    xcrun notarytool submit "$1" --key "$ASC_KEY" --key-id "$key" --issuer "$issuer" --wait --timeout 30m \
        --output-format json > "$work/answer.json" || { cat "$work/answer.json" >&2; stop "Apple cannot be asked"; }
    status=$(plutil -extract status raw "$work/answer.json"); id=$(plutil -extract id raw "$work/answer.json")
    echo "$(basename "$1"): $status ($id)"
    if [ "$status" != Accepted ]; then
        xcrun notarytool log "$id" --key "$ASC_KEY" --key-id "$key" --issuer "$issuer" >&2 || true
        stop "Apple refused it"
    fi
}

say "Build and sign"
(cd "$root/pack" && ceesafec build && out/rexcee_pack --identity "$identity")
codesign --verify --strict --deep "$app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
arch=$(lipo -archs "$app/Contents/MacOS/rexcee_app" | tr ' ' '-')
image=$out/RexCee-$version-macos-$arch.dmg

if [ $local = no ]; then
    say "Notarize the app"
    ditto -c -k --keepParent "$app" "$work/RexCee.zip"
    notarize "$work/RexCee.zip"
    xcrun stapler staple -q "$app"
fi

say "Disk image"
mkdir -p "$out" "$work/image"
ditto "$app" "$work/image/RexCee.app"
ln -s /Applications "$work/image/Applications"
rm -f "$image" "$image.sha256"
hdiutil create -quiet -volname RexCee -srcfolder "$work/image" -fs HFS+ -format UDZO "$image"
codesign --force --timestamp --sign "$identity" "$image"
codesign --verify --strict "$image"

if [ $local = no ]; then
    say "Notarize the disk image"
    notarize "$image"
    xcrun stapler staple -q "$image"
    # As a Mac judges them that fetched them from elsewhere.
    spctl --assess --type execute -v "$app"
    spctl --assess --type open --context context:primary-signature -v "$image"
fi
(cd "$out" && shasum -a 256 "$(basename "$image")" > "$(basename "$image").sha256")
say "$image"
[ $local = no ] || echo "Not notarized: other Macs refuse it."
