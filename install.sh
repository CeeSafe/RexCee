#!/bin/sh
# Installs RexCee, or updates it, from its releases on GitHub (https://github.com/CeeSafe/RexCee/releases):
#
#   curl -fsSL https://raw.githubusercontent.com/CeeSafe/RexCee/main/install.sh | sh
#
# On a Mac it puts RexCee.app into Applications, and a command `rexcee` into ~/.local/bin. On Linux it puts `rexcee` and
# `rexcee_app` into ~/.local/bin, and RexCee among the desktop's programs. It is for the user alone and never asks for a password.
#
#   REXCEE_VERSION=1.5.0       that version and not the latest
#   REXCEE_INSTALL=FOLDER      for RexCee.app on a Mac, for the two programs on Linux
#
# What it fetched is compared with the release's SHA256SUMS before anything is installed. A RexCee that runs goes on.
set -eu

# All of it is read before any of it runs: a download that breaks off does nothing.
main() {
    releases=https://github.com/CeeSafe/RexCee/releases
    version=${REXCEE_VERSION:-}; version=${version#v}
    commands=$HOME/.local/bin

    case "$(uname -s)" in
        Darwin) system=macos;;
        Linux) system=linux;;
        *) fail "there is no RexCee for $(uname -s) here; on Windows use install.ps1";;
    esac
    case "$(uname -m)" in
        x86_64 | amd64) arch=x64;;
        arm64 | aarch64) arch=arm64;;
        *) fail "there is no RexCee for $(uname -m)";;
    esac
    # A shell that is translated on a Mac with Apple's processor says x86_64.
    if [ $system = macos ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" = 1 ]; then arch=arm64; fi
    [ $system-$arch != macos-x64 ] || fail "there is no RexCee for a Mac with an Intel processor yet"
    if [ $system = macos ]; then
        kind=dmg
        # Its programs are for macOS 12 and later.
        [ "$(sw_vers -productVersion | cut -d . -f 1)" -ge 12 ] || fail "RexCee needs macOS 12 or later"
    else
        kind=tar.gz
    fi

    # REXCEE_DOWNLOAD_BASE, the address of a folder with a release's files, is for tests.
    if [ -n "${REXCEE_DOWNLOAD_BASE:-}" ]; then base=$REXCEE_DOWNLOAD_BASE
    elif [ -n "$version" ]; then base=$releases/download/v$version
    else base=$releases/latest/download
    fi

    work=$(mktemp -d "${TMPDIR:-/tmp}/rexcee-install.XXXXXX"); image=; stage=
    trap clean EXIT
    trap 'exit 1' HUP INT TERM

    download "$base/SHA256SUMS" "$work/SHA256SUMS"
    # The files' names have the version in them, so the list tells which one the latest is.
    line=$(grep -E "^[0-9a-f]{64}  RexCee-[0-9.]+-$system-$arch\.$kind\$" "$work/SHA256SUMS" | head -n 1) || true
    [ -n "$line" ] || fail "this release has no RexCee for $system-$arch"
    expected=${line%% *}; file=${line##* }
    version=${file#RexCee-}; version=${version%%-*}
    # Not from `latest`, which may be another one by now.
    [ -n "${REXCEE_DOWNLOAD_BASE:-}" ] || base=$releases/download/v$version
    say "downloading $file"
    download "$base/$file" "$work/$file"
    [ "$(checksum "$work/$file")" = "$expected" ] || fail "$file is not what SHA256SUMS says; nothing was installed"

    if [ $system = macos ]; then on_mac; else on_linux; fi

    case ":$PATH:" in
        *":$commands:"*) ;;
        *)
            say "terminals do not find the command rexcee yet: add this to ~/.zshrc or ~/.bashrc"
            echo "    export PATH=\"$commands:\$PATH\"";;
    esac
    if [ $had = yes ]; then
        say "if RexCee runs, it is still the old one: open its window anew, and for the server run"
        echo "    rexcee server restart      # ends the programs in its terminals"
    fi
}

say() { echo "RexCee install: $*"; }
fail() { say "$*" >&2; exit 1; }

clean() {
    [ -z "$image" ] || hdiutil detach -quiet -force "$image" 2>/dev/null || true
    # The old app goes back when the new one did not take its place.
    if [ -n "$stage" ]; then
        if [ -d "$stage/old.app" ] && [ ! -e "$app" ]; then mv "$stage/old.app" "$app" || return; fi
        rm -rf "$stage"
    fi
    rm -rf "$work"
}

download() {
    if command -v curl > /dev/null 2>&1; then curl -fsSL "$1" -o "$2" || fail "cannot download $1"
    elif command -v wget > /dev/null 2>&1; then wget -q "$1" -O "$2" || fail "cannot download $1"
    else fail "this needs curl or wget"
    fi
}

checksum() {
    if command -v sha256sum > /dev/null 2>&1; then sha256sum "$1" | cut -d ' ' -f 1
    elif command -v shasum > /dev/null 2>&1; then shasum -a 256 "$1" | cut -d ' ' -f 1
    else fail "this needs sha256sum or shasum"
    fi
}

on_mac() {
    folder=${REXCEE_INSTALL:-/Applications}
    # Someone who may not write there has a folder for programs of their own.
    if [ -z "${REXCEE_INSTALL:-}" ] && [ ! -w "$folder" ]; then folder=$HOME/Applications; fi
    mkdir -p "$folder"; folder=$(cd "$folder" && pwd); app=$folder/RexCee.app

    spctl --assess --type open --context context:primary-signature "$work/$file" 2>/dev/null ||
        fail "macOS does not trust $file; nothing was installed"
    mkdir "$work/image"; image=$work/image
    hdiutil attach -quiet -nobrowse -readonly -mountpoint "$image" "$work/$file" || { image=; fail "$file cannot be opened"; }
    # Beside its place, so that it is there at once and whole.
    stage=$(mktemp -d "$folder/.RexCee-install.XXXXXX")
    ditto "$image/RexCee.app" "$stage/RexCee.app"
    { codesign --verify --strict --deep "$stage/RexCee.app" && spctl --assess --type execute "$stage/RexCee.app"; } 2>/dev/null ||
        fail "macOS does not trust the app in $file; nothing was installed"
    had=no
    if [ -e "$app" ]; then had=yes; mv "$app" "$stage/old.app"; fi
    mv "$stage/RexCee.app" "$app"
    say "RexCee $version is in $folder"

    command=$commands/rexcee; program=$app/Contents/MacOS/rexcee
    if { [ -e "$command" ] || [ -L "$command" ]; } && ! grep -q '^# RexCee: ' "$command" 2>/dev/null; then
        say "$command is something else and was left alone; the command is $program"
        return
    fi
    mkdir -p "$commands"
    # In single quotes, whatever the folder's name has in it.
    quoted=$(printf %s "$program" | sed "s/'/'\\\\''/g")
    # No link: the program looks for the app around it.
    printf "#!/bin/sh\n# RexCee: the command line in the app\nexec '%s' \"\$@\"\n" "$quoted" > "$command.new"
    chmod 755 "$command.new"; mv -f "$command.new" "$command"
    say "the command rexcee is in $commands"
}

on_linux() {
    commands=${REXCEE_INSTALL:-$commands}
    mkdir "$work/new"; tar -xzf "$work/$file" -C "$work/new"
    new=$work/new/${file%.tar.gz}
    "$new/rexcee" --version > /dev/null 2>&1 ||
        fail "it does not run here; it needs glibc 2.35 or later (Ubuntu 22.04, Debian 12, Fedora 36); nothing was installed"
    mkdir -p "$commands"; commands=$(cd "$commands" && pwd)
    had=no; [ ! -e "$commands/rexcee" ] || had=yes
    for name in rexcee rexcee_app; do
        # A new file in the old one's place: one that runs can not be written to.
        cp "$new/$name" "$commands/$name.new"; chmod 755 "$commands/$name.new"; mv -f "$commands/$name.new" "$commands/$name"
    done
    licenses=${XDG_DATA_HOME:-$HOME/.local/share}/doc/rexcee
    mkdir -p "$licenses"; cp "$new/LICENSES.txt" "$licenses/LICENSES.txt"
    say "RexCee $version is in $commands"

    # A server has no desktop, and there the command line is enough.
    if [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
        say "there is no desktop here; where there is one, 'rexcee desktop install' puts RexCee among its programs"
        return
    fi
    if "$commands/rexcee" desktop install > "$work/said" 2>&1; then say "RexCee is among the desktop's programs"
    else say "the desktop's list of programs does not have it: $(cat "$work/said")"
    fi
    # The window looks for X11 itself when it opens, so `ldd` does not tell. ldconfig may be out of a user's Path.
    libraries=$(PATH=$PATH:/sbin:/usr/sbin ldconfig -p 2>/dev/null) || libraries=
    case "$libraries" in
        '' | *libX11.so.6*) ;;
        *) say "the window needs X11, which is not here yet: install the package libx11-6 (Debian, Ubuntu) or libX11 (Fedora)";;
    esac
}

main
