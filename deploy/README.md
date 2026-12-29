# Deployment

What turns the packages into files for other people. `pack` builds and signs; the scripts here have them approved and put into
one file each, in `deploy/out`, which is not committed.

| Folder | What it makes | State |
|---|---|---|
| `macos` | `RexCee-VERSION-macos-ARCH.dmg`, signed with a Developer ID and notarized by Apple | `macos/release.sh` |
| `windows` | `RexCee-VERSION-windows-x64.msix`, for the Microsoft Store, which signs it | `windows/package.sh` |
| `linux` | `RexCee-VERSION-linux-x64.tar.gz` and `-arm64`, with the two programs | `linux/package.sh` |

No key, certificate or name of an account belongs in this folder: the scripts take them from the computer that they run on.

## A release

`install.sh` and `install.ps1` in the repository's first folder are what people install RexCee with. They fetch from the latest release and go
by its `SHA256SUMS`, so **every release needs all of these**, or the line in the README fails for someone:

    deploy/macos/release.sh; deploy/linux/package.sh                       # the image and the two archives
    cp pack/out/windows/RexCee-Setup.exe deploy/out/RexCee-Setup-VERSION.exe    # after `out/rexcee_pack windows` in pack
    deploy/sums.sh VERSION                                                 # SHA256SUMS; prints the files to give to `gh release create`
    deploy/tests/install.sh FOLDER                                         # on a Mac and on Linux, with those files in FOLDER
    powershell -File deploy\tests\install.ps1 install.ps1 FOLDER             # on a Windows without RexCee; it removes it again

The Mac's image has its own `.sha256` beside it as before.

## macOS

    deploy/macos/release.sh --local    # builds, signs and checks; nothing is sent to Apple
    deploy/macos/release.sh            # and has Apple notarize it, which takes some minutes

It needs Xcode's tools, a "Developer ID Application" certificate in the keychain, and a key of App Store Connect's API:

| Variable | What | If not set |
|---|---|---|
| `SIGN_IDENTITY` | the certificate, by its name or SHA-1 | the first valid one in the keychain |
| `ASC_KEY` | the key's file, `AuthKey_ID.p8` | the only one in `~/.appstoreconnect/private_keys` |
| `ASC_ISSUER` | the issuer's ID | what `~/.appstoreconnect/issuer-id.txt` says |

The version is the one in `app/ceesafe.toml`. Two things are sent to Apple, the app and then the disk image, so that both open on a Mac
that is offline. When Apple refuses one, its reasons are printed.

A release that GitHub has as a "pre-release" is told only to those with `update-channel = preview`. Once the mark is taken away, all hear of it.

## Linux

    deploy/linux/package.sh            # both; or name x64 or arm64

It needs zig, on any computer. The programs run with glibc 2.35 and later.

## Windows

    deploy/windows/package.sh 1.0.0 me@pc               # deploy/out/RexCee-1.0.0-windows-x64.msix
    deploy/windows/package.sh 1.0.0 me@pc --register    # and installs it there, to try it

The programs are built here, with zig, and packed over ssh on a computer with Windows and its SDK. The package is not signed and
cannot be installed as it is: Microsoft signs it once the Store has approved it. So no certificate has to be bought, and nobody is
warned of an unknown publisher. `--register` needs Developer Mode there; `Get-AppxPackage Marivil.RexCee | Remove-AppxPackage` removes it.

- `identity.psd1` is what Partner Center gave RexCee. Every published package has it, so it is no secret.
- **The Store takes no version that begins with 0**, and each upload needs a higher one.
- Partner Center asks why the package wants `runFullTrust`: it is a terminal, which runs the user's own programs.
- To check a package as Microsoft does: `appcert.exe test -appxpackagepath FILE -reportoutputpath REPORT.xml`, from the SDK.

What is different in a package:

- What it makes in AppData only it can see, and it cannot reach a socket there. So its server and a new configuration are in
  `%USERPROFILE%\.rexcee`. The programs in its terminals run outside of the package, and their files are where they always are.
- RexCee from the Store and from RexCee-Setup.exe have a server each, and do not see the other's sessions.
- "Start at Login…" opens Windows' own settings, since a package may not change that itself.
- Removing a package that was registered leaves its server running. What removing or updating one from the Store does to it is not known.
