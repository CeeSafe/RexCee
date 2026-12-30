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
5. **`unsafe` in three files**, wire/src/system.cee, windows.cee and mac.cee (the global key, addresses, the Dock). The first two have the pseudo-terminals, the socket and the wait. On
   Windows two threads carry a pseudo-console's bytes to a Unix socket, so that the server's loop is the same.
6. **Own names, socket and folder.** RexCee and Rex run side by side.

## Phases

| # | What | State |
|---|---|---|
| 0 | Investigation, SPEC.md | done |
| 1 | model: state, layout, JSON | done |
| 2 | wire: frames, socket, pseudo-terminals | done on macOS, Windows 11 and Linux |
| 3 | server: sessions, blocks, show and replay, wait, capture | done |
| 4 | cli: new, ls, run, split, send, send-key, capture, wait, focus, zoom, move, swap, resize, rename, close, undo, float, notify, do, marks, config, keys, completion, events, api, server | done |
| 5 | app: sidebar, tabs, blocks, edges, palette, keys, names, text size | done; see below |
| 6 | Daily use: find, prompt jumps, floating blocks, undo close, unread marks, bell and notifications, `do`, wait for text or quiet, JSON answers everywhere | done; see below |
| 7 | Set up: a configuration file with keys and themes, `config check` and reload, completion, light theme | done; see below |
| 8 | macOS: an app bundle with an icon, signing, menus, start at login, address scheme, quick terminal | done, signed for one Mac; see below |
| 9 | Hosts: `ssh host rexcee pipe` as the socket, in the window and for every command; cp and forward as blocks | done, with the system's ssh; see below |
| 10 | Windows: ConPTY, live test, the app | done, on x86-64, with an installer (`setup`) |
| 11 | Linux as a tested platform | done, on Ubuntu 24.04: the command line on x86-64 and ARM, the window on ARM |
| 12 | Pairing, private networks | done as `rexcee pair`: ssh with a key for RexCee alone, or for looking on; no listener of our own (docs/PAIRING.md) |
| 13 | An icon in Windows' tray and macOS's menu bar that shows, starts and stops the server | done as a program of its own (`tray`); see below |
| 14 | Level with Rex in what the window does: go to anything, back and forward, moving and closing, clear, scroll | done; docs/PARITY.md has this and the phases after it |
| 15 | Settings, listed in the window and written into the file | done; not tried: Option as Alt on a real keyboard |
| 16 | Copy mode; keys that follow one another; modes | done; not tried with a real keyboard |
| 17 | More on the command line: place, inspect, clients, open, the log, steps in one call, captures with colours | done |
| 18 | Sessions come back after a restart of the server | done; not tried: a restart of the computer |
| 19 | Activity: what programs say they are doing | done; not tried: the sounds by ear, the number in a real Dock |
| 20 | Other computers: all connected, ports and sockets both ways, the ssh agent, folders and files | done; not tried: with a second real computer |
| 21 | Values, conditions, own commands and reactions in the configuration | done |
| 22 | New versions, a move-in from other terminals, Finder's service, the server at login on all systems | done; not tried: login on Linux |
| 23 | A form for the settings, with keys, computers and colours, that checks each change | done; not tried by hand, nor in a window on Windows |
| 24 | Dropped files, pictures from the clipboard, links of programs | done; not tried by hand in a real window |
| 25 | More settings for looks and windows, themes of the user's own | done |
| 26 | Floating blocks that are put away, commands with words, more of the copy mode | done |
| 27 | Ports and programs of blocks, the server started anew, a diagnosis, a guide for coding agents | done |
| 28 | A new version takes the old one's place on a Mac, if its makers and Apple signed it | done |


AppleScript and Shortcuts need more Objective-C classes than Finder's service, which is made as the program runs. The same holds for a GPU renderer: CeeUI's own is used.

## What is known to be missing in what is done

- The replay after a reattach has no caret position of its own nor the modes a program set (CEESAFE_FINDINGS.md, 5). A program that
  fills the screen is made to draw again; a shell is fine.
- A block shown by two windows of different size has the size that was asked for last.
- Control with `_` or `/` does not reach programs from the app.
- After a restart of the server its sessions come back with new shells; no program is started again. What a block showed in the last 30
  seconds before a crash may be missing.
- On Windows a block's name and folder are those it started with, and a `.cmd` file such as `npm` has to be run as
  `rexcee run -- cmd /c npm …`.
- Prompt jumps need a shell that marks its prompts (`rexcee marks zsh`, `bash` or `powershell`; fish 4 does by itself), and reach
  only prompts written since the window showed the block: the replay has no marks (CEESAFE_FINDINGS.md, 15).
- A notice becomes one of the system's while the window has no focus. On macOS that needs RexCee.app, and the user's permission,
  which the system asks for at the first notice; this has not been tried yet. A bell is only the dot everywhere.
- Hosts are reached by the system's `ssh`, since ceessh is a server only (CEESAFE_FINDINGS.md, 25). The window cannot be asked for a
  password: it needs a key, or an agent. The command line can.
- The window shows one computer at a time, and stays connected to the others. `rexcee do` on a host does not reach the window
  (docs/PAIRING.md).
- A connection that broke is made again by the window, but not by a command: `rexcee -H laptop run` or `wait` ends with an error. The
  window notices a silent end after 15 to 20 seconds, and shows nothing of the host meanwhile. A host that it never reached is not tried
  again by itself. This was tried on macOS alone.
- The quick terminal can be on another computer; addresses are this computer's only.
- The way was tried from macOS to Windows 11 and to Ubuntu 24.04, not to another Mac, nor from Linux.
- `rexcee pair` was tried on macOS and Linux with OpenSSH. On Windows it shows an administrator the line to add; for other users it was
  never tried there. A device that is removed keeps the connection that it has.
- RexCee.app is signed for the Mac it was made on. For others it needs a Developer ID (`rexcee_pack --identity`) and Apple's
  notaries: `deploy/macos/release.sh` does that. Apple accepted 0.3.1; nobody opened it on another Mac yet. It is for Apple silicon
  alone. It tells of a newer version, and installs it on a Mac only.
- The quick terminal's key is macOS's only; elsewhere the command `quick` shows it. It appears at once and does not slide, on
  the screen of the main window. That it hides when another window has the keys was not tried on a real screen. The key is taken by its place on an American keyboard.
- `rexcee server install` was tried up to what it writes, not with a login.
- RexCee-Setup.exe is not signed: a downloaded one is stopped by SmartScreen until the user says otherwise. It is for x86-64 alone.
  The package for the Microsoft Store (deploy/windows) was tried on one computer and passed Microsoft's kit, but was not handed in.
  Its start at login, and what an update does to a server that runs, were not tried.
- On Windows the installer has the system open `rexcee://` addresses with RexCee. That part of it was never run; the program with such an
  address was.
- The icon in the tray looks at this computer's server alone, not at hosts. It starts with the window, or at login once "Start at Login" is
  chosen; that was tried up to what it writes, not with a login. On the Mac that is an entry apart from `rexcee server install`.
  While its question is open the icon does nothing else. A quiet update on Windows leaves the old icon running until it is ended.
  Linux has none, as CeeSafe has none there (CEESAFE_FINDINGS.md, 31).
- The installer's own test (`setup/tests/live.ps1`) was not run since the icon came: removing it with the icon there is untried.
- Removing RexCee on Windows ends its server first. If its window is open then, it asks for that to be closed and to begin again.
- A font that
  is chosen counts once the window is opened anew. The window sees that the file changed while it is used, not in the background.
- Completion for fish and the marks for bash and PowerShell were never run in those shells.
- `rexcee do` does what the app's commands do, by their names. It takes no arguments for them and runs no scripts.
- What was closed comes back for 15 seconds, and is ended when the server is.
- RexCee.app was tried on a real screen by a script: the global key, typing, menus, closing, reopening, addresses. Nobody has worked
  in it for a day yet, on Windows only its start and its first terminal were seen on a real screen, and on Linux it had
  an X server without a screen.
- On Linux the window needs X11 (`libX11`); under Wayland it should come by way of XWayland, which was not tried. `install.sh` puts it in place; there is no package for apt or dnf;
  `rexcee desktop install` makes the entry among the desktop's programs, which was tried with GNOME's `gio` and no whole desktop.
- Where systemd is set to end what a login started (`KillUserProcesses=yes`), a server started over ssh ends with it. Ubuntu is not.

## How it is checked

| Check | What it shows |
|---|---|
| `ceesafec test` in each folder | the configuration, completion, layouts, JSON, frames, the server's methods, keys |
| `cli/tests/live.sh` | a real server with real shells: exit codes, signals, quoting, much output, one server only, nothing left behind |
| `cli/tests/live.ps1 rexcee.exe` | the same on Windows, with PowerShell and cmd |
| `python3 ../CeeUI/tools/window_png.py --step … app/out/rexcee_app out.png` | the window, with clicks and typing |
| `cd pack && ceesafec build && out/rexcee_pack` | that the bundle is made and its signature holds |
| `ceesafec build --target linux --arch x86_64 --cc …` in cli | that Linux still compiles |
| `cli/tests/own.sh` | commands and reactions of the configuration |
| `cli/tests/kept.sh`, `cli/tests/comeback.sh` | sessions and programs after a restart of the server, and what programs report of how they start again |
| `cli/tests/agents.sh` | what coding agents are told, and that the rest of their files stays |
| `cli/tests/hosts.sh` | ports, sockets and the ssh agent, with an sshd of its own |
| `cli/tests/pair.sh` | paired devices and those that only watch, with an sshd of its own |
| `app/tests/again.sh`, on macOS | connections that end under the window and are made again |
| `app/tests/form.sh`, on macOS | the form for the settings, by clicks and typing, and what the file has then |
| `app/tests/floats.sh`, on macOS | floating blocks that are put away, keys with words, focus around the edges |
| `app/tests/window.ps1 FOLDER`, on Windows | several windows, addresses, the form, recent folders, the background, with nothing on the screen |
| `app/tests/parts.ps1 FOLDER`, on Windows | questions of scripts, menus by a secondary click, longer texts, the session used last, programs that say how they start again |
| `app/tests/apart.sh`, on macOS | blocks in the background, names of connected windows, the terminal type |
| `app/tests/small.sh`, on macOS | folders used lately, the chosen ssh agent |
| `app/tests/runs.sh`, on macOS | ports and programs of blocks, the server started anew, the diagnosis, the guide for agents |
| `deploy/macos/updates.sh IMAGE`, on macOS | that RexCee.app replaces itself by a newer one that is signed and notarized, and by nothing else |
| `cli/tests/fixed.sh`, as root in a Linux container | what an administrator fixes, and that a file others could write is not trusted |
| `cli/tests/fixed.ps1 FOLDER`, as an administrator on Windows | the same with the registry, which it leaves as it was |
| `app/tests/linux.sh FOLDER`, on Linux | the window with real keys and clicks, on a display that nobody sees |
