# Level with Rex

What Rex says that it does and RexCee does not yet, and in which order that is to come. The source is what Rex 1.0.2 tells of itself:
the help of its commands, and the lists of actions, methods and kinds of blocks that its command line prints. Its window lists 239
actions, of which about 90 are single settings. RexCee's has 134 commands, 4 more that take a text or a number, and 101 settings; before phase 14 it had 47 commands.

| Phase | What comes | State |
|---|---|---|
| 14 | **The window's actions.** A list to go to any session, window or block; back and forward; splits to all sides and where there is room; blocks that move, go to another window or get their own; windows and sessions in another order or place; close all others; scroll, clear, reset; copy a block's number or folder; full screen | done |
| 15 | **Settings.** Font and its fallbacks, line height, cursor, contrast, padding, copy on select, focus that follows the mouse, dimmed blocks without the keys, the edge of the one with them, ask before closing, folder of new sessions, the Option key; a list of settings in the window; the file read again when it changes | done, but for the fallbacks: CeeUI finds those itself |
| 16 | **Keys.** Copy mode: move, select, find and copy with the keys alone. Modes, and keys that follow one another, with hints | done; rectangles in copy mode came with phase 26 |
| 17 | **Command line.** capture as HTML or with colours, and without wrapped rows; `--env`, `--shell`, anchors by session and window; wait for a window or a session; order and move windows; inspect; clients; open a file or an address where the window is; logs; several steps in one call with arguments; key press and release | done, but for key press and release, which no terminal protocol here tells programs apart, and files of another computer, which `cp` brings |
| 18 | **Sessions that outlive the server.** Layout, names, folders and past are kept in a file and come back after a restart; limits; logs of the server | done; programs that start again came with phase 30 |
| 19 | **Activity.** What programs say of their state (working, blocked, failed, done); a list of it in the sidebar; mute, mark as unread, sounds, a number in the Dock; filter the sidebar, fold sessions, choose where tabs stand | done; the number is in a Mac's Dock only, and the volume of sounds is a Mac's only |
| 20 | **Other computers.** All connected at once; add and remove them in the window; forward the other way, Unix sockets, the ssh agent; a list of forwards; go to a folder, insert a path or a file | done; pictures and dropped files came with phase 24 |
| 21 | **A configuration that is a program**: conditions, keys with several steps, own commands, and reactions to events | done, in a small language of its own: docs/CONFIGURATION.md |
| 22 | **Systems.** Updates in the app; a move-in from another terminal's settings; services for Finder; start at login on Linux and Windows for the server | done; a new version is told and not installed, and iTerm2 is not among the terminals |

A second comparison of Rex's own lists with RexCee found more that was missing:

| Phase | What comes | State |
|---|---|---|
| 24 | **Files, pictures, links.** Files dropped on a block and pictures from the clipboard, to other computers too; links that programs open go to where the window is | done; on Linux no pictures, on Windows no `BROWSER` |
| 25 | **Looks and window.** Padding by direction, colours of the selection's text and of the cursor, bright bold, a cursor that programs leave alone, the sidebar's text size and width, wide tabs, what the window does after the last session, equal splits, themes from files | done; the pace of the cursor, ligatures are CeeUI's; space between letters came with phase 38 |
| 26 | **Floating blocks and keys.** Put floating blocks away, their order; in copy mode a jump to a character and rectangles; commands with arguments on keys; focus around the edges | done |
| 27 | **Server and diagnosis.** The ports that programs listen on, what a block runs, restart of the server from the window, a report to copy, a guide for coding agents | done |
| 28 | **Updates that install themselves** on a Mac | done; off unless the user wants it |

A third comparison, after 1.3.0, found these. They compare lists, not how each thing behaves:

| Phase | What comes | State |
|---|---|---|
| 29 | **Several windows.** More than one window of the app; a session or a window that goes to another one | done; tried with windows that a script plays, not yet on a real screen. Which were open is not kept |
| 30 | **Programs that start again.** A program tells the command that brings it back after the server was restarted; the user allows it | done: `rexcee resume`. It waits at the prompt, unless the user wants it run |
| 31 | **Addresses and entries.** `rexcee://` on Windows and Linux, and an entry among Linux's programs | done |
| 32 | **Smaller things.** Folders used lately, a chosen socket of the ssh agent, colour and strength of the active block's edge, block headers and a toolbar that hide, icons of windows | done; the icons are letters on a colour, not the logos of programs |
| 33 | **Command line.** A terminal type of RexCee's own for other computers, names for connected windows, blocks without a window, a channel for updates | done; no version was put into the channel yet |

A fourth comparison, after 1.4.0, read Rex's public reference pages (actions, settings, commands, events) and its list of changes up to
its server 1.1.0-preview.4. It found:

| Phase | What comes | State |
|---|---|---|
| 34 | **Links and questions.** Addresses and names of files in a terminal open with a click, which the window did not do at all; links to other programs ask first; programs reach the clipboard (OSC 52); closing asks while a program is at work; the time to undo; notices of programs can be off | done. Clicks were played by a script, not tried by hand |
| 35 | **Quick terminal and tabs.** Its edge, size and computer, and whether it hides when it loses the keys; the last window of a session closed without the session; generated titles before those of shells; the corner of floats that were put away | done; it opens on the main window's screen, and on no other by choice |
| 36 | **Command line.** The list of methods with what they take; hosts added, changed, removed and checked; completion for nushell; a page of there opened here for as long as it is needed | done; the completion for nushell was not tried in it |
| 37 | **Events.** A block's title, program, ports, size and state; windows renamed or made active; clients that come and go, for reactions in the configuration | done, but for text that was selected or put on the clipboard and links that were clicked |
| 38 | **Looks.** Fonts for bold and italic, the colours of a selection, the thickness of the cursor, clear windows, how the edges of terminals are filled, iTerm2's colour files | done but for two: fonts for bold and italic, space between letters, the cursor's width and its look without the keys, the places of tabs, sidebar and notices, a menu and pages for the settings. iTerm2's colours, by the command and in the settings; a window's opacity on macOS and Windows. Not: backgrounds alone that are clear while the text is not, and edges of terminals in the colour of the program beside them (CEESAFE_FINDINGS.md, 36 and 37) |
| 39 | **Blocks of other kinds.** A browser of files and a viewer (text, tables, JSON, pictures, what is in archives) | done as programs of the terminal, `rexcee files` and `rexcee view`, so that they work in every block. Files dropped on the list are copied there. Own keys for them came with phase 55. Not: dragging files out of the list, and pictures finer than cells (CEESAFE_FINDINGS.md, 38) |
| 40 | **Blocks of another computer** beside those of this one, in one window | done: `--on HOST` with `new`, `run`, `split` and `float`, and two commands in the window. Its program goes on there when the connection breaks or this server restarts. Files dropped on such a block, and clicks on its paths, came with phase 55 |

A fifth comparison, after 1.5.1, read the pages on custom UI, program resume and device policy too, and the list of changes up to December 2026. It found:

| Phase | What comes | State |
|---|---|---|
| 41 | **Questions.** A script or a command of the configuration asks its user something in the window, a text or one or several of a list, and goes on with the answer | done: `rexcee ask` and `client.ask`. Not: pictures beside the items |
| 42 | **Menus of windows and blocks** by a secondary click: read or unread, mute, order, join another window, rename, close. A long text written in peace and then sent to the block | done: also for sessions, for links and on a block's head; the `write` command, with files, pictures and a text that stays for each block. Not: menus of computers |
| 43 | **What a session remembers and shows.** Muted windows and folded sessions after a restart, checked and filled where they are missing; closing a session goes to the one used last; going to a session shows the window that waits for its user | done: mutes and folds were kept already, now also by Undo Close; a new window begins with the session that showed last, also after a restart; the command `session-last` |
| 44 | **Programs that say how they start again** (the Program Resume Protocol, OSC 7577), with the user's consent, beside `rexcee resume` | done: Enter starts it from the new shell, and no shell reads its words. Not: as the block's first process in place of a shell |
| 45 | **Coding agents.** `rexcee guide` put where each agent looks for it, kept up to date and taken away again | done: `rexcee agents` for Claude Code, Codex, OpenCode, Pi and Antigravity; sessions of the first two come back after a restart, on Windows since phase 51. Not: names of sessions by their task; tried with programs that play the agents, not with the agents themselves |
| 46 | **Keys in the settings.** Pressed instead of written, grouped, and searched by what they are | done: also the quick terminal's key. Not: keys that follow one another, which are written in the file |
| 47 | **Rules for a company's computers.** Settings that an administrator fixes in a file that the user cannot change | done: docs/ADMINISTRATORS.md. Also turns off other computers, and pairing. Not: a profile of macOS, and an oldest version |

A sixth comparison, after 1.6.0, read the pages on resume rules, on Windows and on servers, and the list of changes up to 29 December 2026.
It found:

| Phase | What comes | State |
|---|---|---|
| 48 | **The mouse.** Windows and blocks go to another place by dragging them; a card with what is in a window, when the pointer rests on it | done. Not: files between the list and other apps, and floating blocks, which a drag moves inside their window |
| 49 | **Rules for what starts again.** Which programs, and in which folders; programs that do not say themselves how | done: `again` lines in the configuration. Not: on Windows, a program that says nothing; and rules in the settings' form |
| 50 | **Other computers and servers.** RexCee put on another computer from here, over ssh; what to check when one cannot be reached; a server that starts with the computer | done: `rexcee hosts install`, advice in the window and in `hosts check`, `server install --at-boot` on Linux. Not: on Windows, whose Defender takes a program for harmful that has itself started so; a server that several users share |
| 51 | **Windows.** An entry in Explorer's menu for a folder, a number at the taskbar's button, sessions of coding agents that come back | done: the installer writes the entry, for folders, drives and the empty place in a folder; Claude Code and Codex come back after a restart. Tried on Windows 11 with a program that plays the agent; the number has not been seen at a real taskbar. Not: an entry in the first menu of Windows 11, which takes a package that is signed, nor any from the Store's package |
| 52 | **Smaller things.** `%` in copy mode, Ctrl+J and Ctrl+K in lists, a question before a link whose text names another address, the 256 colours by the theme, states that can be hidden each, what a blocked program says in place of its window's title | done, but for the 256 colours, which the terminal of CeeSafe's editor fixes (CEESAFE_FINDINGS.md, 41) |

A seventh comparison, after 1.7.0, went once more through the lists of actions, settings, commands and methods, and the list of changes up
to 29 December 2026. What it names was looked up in RexCee's sources, not tried. It found:

| Phase | What comes | State |
|---|---|---|
| 53 | **Shells and small things of the window.** A block that was opened with another shell gets that one after a restart, not the usual one; removing a computer asks first; empty space at the end of what is pasted is left out; the bar with the tabs hides while there is one; all settings back to how they came, with a copy of the file; the configuration's folder opened; a terminal's text at the bottom | done; the text is at the bottom until something went up into the past. Also: a text of more than 256 KB is pasted whole by the keys too. Not: text only in the theme's colours (CEESAFE_FINDINGS.md, 42) |
| 54 | **Other computers.** One that wants more than a key: the window's ssh asks nothing now, so its questions and the links in them are to be shown; several addresses for one computer; its name and address changed in the settings, with what is wrong with it; one login of ssh for several connections (not on Windows) | done: the questions stand where the blocks will be, only for the computer that shows; one that does not show is tried with keys alone. Checked with OpenSSH on all three systems. Forwarded ports keep a login of their own, as they would outlive their window in a shared one. Not: passwords that are remembered (an ssh agent does that for keys), a jump host in the form (`ProxyJump` in ssh's own configuration works), and a choice among several agents that run |
| 55 | **Files.** Files dropped on a block that is another computer's, and clicks on its paths; the keys of the browser and the viewer to choose, and what they do as methods; which program opens which kind of file; a limit for files that were dropped | done: files go into the folder of a shell at its prompt, else apart, where the oldest make room; a click opens a file there in a block; `open .md = less` lines; `files-key` and `view-key` lines; `rexcee act`. Not: several files at once on the way, a look at how much is free on the disk, and what a list or viewer of another computer does by name, which only that computer's own `rexcee act` reaches |
| 56 | **Scripts and agents.** Events for text that was copied and links that were clicked; `run` in a shell that has read its user's setup; keys by their place on the keyboard; agents that name a session by its task | done: `copied` and `link`; `--interactive`, not on Windows; `cmd-[KeyQ]`, for keys that type something, on Linux by X11's first layout; `rexcee agents install --name-sessions on` |
| 57 | **Systems.** Each terminal in a group of its own on Linux, so that one that takes all memory does not end the others; the quick terminal left out of a shared screen; the icon in the Dock, the menu bar or both; looking for a new version each hour or week; scrolling with a finger on Windows | done, but for the finger, which waits for CeeSafe; the groups in the service of `rexcee server install`; `quick-private`, not on Linux; `dock`; `look-for-updates` with hour, day or week |

Larger, and each a decision of its own: a server that several users share, or that lets each in as themselves; packages for Linux's own
package managers, and FreeBSD; blocks that a user's script draws; RexCee as Windows's terminal for all console programs, and the first menu of
Windows 11, which takes a signed package; a microphone and a speaker over the connection, which Rex calls an experiment.

These wait for CeeUI or CeeSafe: fingers on a touch screen of Windows or Linux, ligatures, the pace of the cursor's blinking, smooth scrolling, trackpad
gestures, files dragged out to other programs, animations, an icon in Linux's tray, windows whose background alone is clear, edges of terminals in a program's colour, the colours
from 16 to 255 by the theme, text only in the theme's colours, and links with words of their own in a window that comes to a session later.

## What needs a decision

- **The configuration's language.** Decided: a small one of our own, in the same file. Rex reads Lua, so its scripts have to be written
  anew. Rex describes the arguments of its actions; here a value is what it looks like.
- **A telephone.** Rex pairs with its own app for the iPhone. RexCee has none, so `rexcee pair` lets in what speaks ssh.
- **A private network in the server.** Rex can be a device of a Tailscale network itself. RexCee is reached over ssh, which works over such a
  network too, but does not join one by itself (docs/PAIRING.md). Any VPN that
  runs as a program of its own can be that network.

## What cannot be done now

- AppleScript and Shortcuts need more of Objective-C than the one class that Finder's service has, which is made as the program runs
  (wire/src/mac.cee).
- Cursor shaders, Display P3 and smooth resizing belong to a renderer on the graphics card. CeeUI's own is used.
- Quick Look needs a class of the system's as well.

## What is not wanted

Rex's own language for block plugins, its onboarding, its app icons to choose from and its accounts are its own ways, and not taken over.
