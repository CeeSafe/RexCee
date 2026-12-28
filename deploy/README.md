# Deployment

What turns the packages into files for other people. `pack` builds and signs; the scripts here have them approved and put into
one file each, in `deploy/out`, which is not committed.

| Folder | What it makes | State |
|---|---|---|
| `macos` | `RexCee-VERSION-macos-ARCH.dmg`, signed with a Developer ID and notarized by Apple | `macos/release.sh` |
| `windows` | a signed `RexCee-Setup.exe` | to come; until then `rexcee_pack windows` makes one that is not signed |

No key, certificate or name of an account belongs in this folder: the scripts take them from the computer that they run on.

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
