#!/bin/sh
# Makes RexCee's archives for Linux, on any computer that has zig. See ../README.md.
#   deploy/linux/package.sh [x64] [arm64]      without a name both
set -eu
root=$(cd "$(dirname "$0")/../.." && pwd); out=$root/deploy/out
version=$(sed -n 's/^version = "\(.*\)"$/\1/p' "$root/app/ceesafe.toml" | head -1)
[ -n "$version" ] || { echo "package.sh: the app has no version" >&2; exit 1; }
[ $# -gt 0 ] || set -- x64 arm64
work=$(mktemp -d "${TMPDIR:-/tmp}/rexcee-linux.XXXXXX"); trap 'rm -rf "$work"' EXIT
mkdir -p "$out"
for arch in "$@"; do
    # The oldest glibc that it runs with: that of Ubuntu 22.04.
    case $arch in
        x64) processor=x86_64 target=x86_64-linux-gnu.2.35;;
        arm64) processor=arm64 target=aarch64-linux-gnu.2.35;;
        *) echo "package.sh [x64] [arm64]" >&2; exit 2;;
    esac
    # ceesafec takes one program for `--cc`. `-s` leaves out what only a debugger reads, the folders of this computer among it.
    printf '#!/bin/sh\nexec zig cc -target %s -s "$@"\n' "$target" > "$work/cc-$arch"; chmod +x "$work/cc-$arch"
    name=RexCee-$version-linux-$arch
    mkdir "$work/$name"
    (cd "$root/cli" && ceesafec build --target linux --arch $processor --cc "$work/cc-$arch" -o "$work/$name/rexcee")
    (cd "$root/app" && ceesafec build --target linux --arch $processor --cc "$work/cc-$arch" -o "$work/$name/rexcee_app")
    cp "$root/LICENSES.txt" "$work/$name"
    # No name of who made it, and nothing of macOS's own.
    COPYFILE_DISABLE=1 tar -C "$work" --no-xattrs --no-mac-metadata --uid 0 --gid 0 --uname root --gname root -czf "$out/$name.tar.gz" "$name"
    echo "$out/$name.tar.gz"
done
