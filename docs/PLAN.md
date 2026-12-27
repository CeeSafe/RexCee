# Plan

RexCee does what docs/SPEC.md describes, in pure CeeSafe: no C file in any package here, and only libraries of
github.com/CeeSafe.

## Decisions

1. **Clean room.** SPEC.md is written from what Rex says of itself; code is written from SPEC.md.
2. **The server owns the state.** Clients send wishes and get the whole state back with each change. Nothing is guessed in a
   client, so two clients cannot differ.
3. **One thread, one poll loop** in the server. No locks; at rest it does nothing.
4. **The server has a terminal for each block**, from ceesafe-editor's `code_terminal`. A client that comes later gets a picture
   of it, and `capture` works without any client.
5. **`unsafe` in one file**, wire/src/system.cee, which has the pseudo-terminals, the socket and `poll`.
6. **Own names, socket and folder.** RexCee and Rex run side by side.

## Phases

| # | What | State |
|---|---|---|
| 0 | Investigation, SPEC.md | done |
| 1 | model: state, layout, JSON | done |
| 2 | wire: frames, socket, pseudo-terminals | done on macOS; type-checked for Linux, never run there |
| 3 | server: sessions, blocks, show and replay, wait, capture | done |
| 4 | cli: new, ls, run, split, send, send-key, capture, wait, focus, zoom, move, swap, resize, rename, close, events, api, server | done |
| 5 | app: sidebar, tabs, blocks, edges, palette, keys, names, text size | done; see below |
| 6 | Daily use: find, prompt jumps, floating blocks, undo close, unread marks, bell and notifications, `do`, wait for text or quiet, JSON answers everywhere | open |
| 7 | Set up: a configuration file with keys and themes, `config check` and reload, completion, light theme | open |
| 8 | macOS: an app bundle with an icon, signing, menus, login service, address scheme, quick terminal | open |
| 9 | Hosts: `ssh host rexcee pipe` as the socket, then cp and forward as blocks; ceessh as the client | open |
| 10 | Linux as a tested platform; then Windows, which needs ConPTY and named pipes in wire | open |
| 11 | Pairing, private networks | open; needs a threat model first |

AppleScript, Shortcuts and Finder services need Objective-C classes, which CeeSafe cannot declare in a package without C or
Objective-C files; whether the runtime can offer them is to be asked there. The same holds for a GPU renderer: CeeUI's own is used.

## What is known to be missing in what is done

- The replay after a reattach has no caret position of its own nor the modes a program set (CEESAFE_FINDINGS.md, 5). A program that
  fills the screen is made to draw again; a shell is fine.
- A block shown by two windows of different size has the size that was asked for last.
- Control with `_` or `/` does not reach programs from the app.
- The state is not kept when the server ends: sessions are gone after a restart of the computer.
- The app was driven through CeeSafe's scripted window, which draws off the screen, and its keys with modifiers in tests. It has
  not been used by hand on a real screen yet.

## How it is checked

| Check | What it shows |
|---|---|
| `ceesafec test` in each folder | layouts, JSON, frames, the server's methods, keys |
| `cli/tests/live.sh` | a real server with real shells: exit codes, signals, quoting, much output, one server only, nothing left behind |
| `python3 ../CeeUI/tools/window_png.py --step … app/out/rexcee_app out.png` | the window, with clicks and typing |
| `ceesafec check --target linux` in wire | that Linux still compiles |
