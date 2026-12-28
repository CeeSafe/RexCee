#!/bin/sh
# Makes RexCee's package for the Microsoft Store: the programs are built here, and packed on a computer with Windows.
#   deploy/windows/package.sh VERSION USER@COMPUTER [--register]
set -eu
[ $# -ge 2 ] || { echo "package.sh VERSION USER@COMPUTER [--register]" >&2; exit 2; }
version=$1; host=$2; register=
[ "${3:-}" = --register ] && register=-Register
here=$(cd "$(dirname "$0")" && pwd); root=$here/../..; out=$root/deploy/out
(cd "$root/pack" && ceesafec build && out/rexcee_pack windows)
work=$(mktemp -d "${TMPDIR:-/tmp}/rexcee-package.XXXXXX"); trap 'rm -rf "$work"' EXIT
name=rexcee-package
mkdir -p "$work/$name/layout" "$out"
cp "$root"/pack/out/windows/rexcee.exe "$root"/pack/out/windows/rexcee_app.exe "$root"/pack/out/windows/rexcee_tray.exe "$work/$name/layout"
cp -R "$root/pack/out/windows/Assets" "$root/pack/out/windows/LICENSES.txt" "$work/$name/layout"
cp "$here/package.ps1" "$here/identity.psd1" "$here/AppxManifest.template.xml" "$work/$name"
# In the user's folder there, where a package that was registered runs from. The programs of the one before go on when it is
# removed, and would hold their files: they are ended, with their sessions.
ssh "$host" "powershell -NoProfile -Command \"Get-AppxPackage Marivil.RexCee | Where-Object IsDevelopmentMode | Remove-AppxPackage; Get-Process rexcee* | Where-Object Path -like '*\\$name\\layout\\*' | Stop-Process -Force; Start-Sleep 1; Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $name; exit 0\""
scp -q -r "$work/$name" "$host:"
ssh "$host" "powershell -NoProfile -ExecutionPolicy Bypass -File $name\\package.ps1 -Version $version $register"
scp -q "$host:$name/*.msix" "$out"
[ -n "$register" ] || ssh "$host" "powershell -NoProfile -Command \"Remove-Item -Recurse -Force $name\""
ls -l "$out"/*.msix
