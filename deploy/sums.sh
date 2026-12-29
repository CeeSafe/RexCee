#!/bin/sh
# Makes SHA256SUMS, which install.sh and install.ps1 go by, from a version's files in deploy/out. A release gets all of them:
#   deploy/sums.sh VERSION [FILE...]      without names all that are there; prints them, for `gh release create`
set -eu
version=${1:?sums.sh VERSION [FILE...]}; shift
cd "$(dirname "$0")/out"
if [ $# = 0 ]; then
    for file in "RexCee-$version-macos-arm64.dmg" "RexCee-$version-linux-x64.tar.gz" "RexCee-$version-linux-arm64.tar.gz" \
        "RexCee-Setup-$version.exe"; do
        if [ -f "$file" ]; then set -- "$@" "$file"; else echo "sums.sh: there is no $file" >&2; fi
    done
fi
[ $# -gt 0 ] || exit 1
# One folder for each version, since the list's name is always the same.
mkdir -p "sums-$version"
shasum -a 256 "$@" > "sums-$version/SHA256SUMS"
for file in "$@" "sums-$version/SHA256SUMS"; do echo "$PWD/$file"; done
