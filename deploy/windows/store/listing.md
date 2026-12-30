# The listing in the Microsoft Store

What was entered in Partner Center, in its order. Change it here and there alike.

## Properties

| Field | Value |
|---|---|
| Category | Developer tools |
| Privacy policy | Yes: https://github.com/CeeSafe/RexCee/blob/main/docs/PRIVACY.md |
| Website | https://github.com/CeeSafe/RexCee |
| Support contact | https://github.com/CeeSafe/RexCee/issues |
| System requirements | Keyboard and mouse. Windows 10 version 1809 or later, 64-bit x86 |

## Pricing and availability

Free, in all markets, without a trial, for the public. A submission that passed waits for "Publish now".

## Listing, English (United States)

**Product name**: RexCee

**Short description** (up to 1000, the first 270 count most)

> Terminals that stay. Split them, name them and close the window: your programs keep running, and everything is where you left it when you open RexCee again.

**Description** (up to 10,000)

> RexCee is a terminal that keeps your work running. Close the window by accident or on purpose, and your programs carry on in the background. Open it again and every session, tab and split is as you left it.
>
> KEEP EVERYTHING IN ITS PLACE
> Give each project a session of its own. Split a window to the right or downwards, make one part fill the window for a moment, or let one float above the others. Closed something too soon? You have 15 seconds to bring it back.
>
> FIND YOUR WAY
> Every command is in one list that you can search, with its key beside it. Jump from prompt to prompt, search what a terminal has shown, and see at a glance which one has something new.
>
> YOUR OTHER COMPUTERS TOO
> With RexCee on another computer, its sessions show in the same window over your own ssh connection. If the network drops, RexCee connects again by itself. You can also give a device a key that lets it watch but not type.
>
> MADE FOR SCRIPTS
> The command "rexcee" does from any terminal what the window does: start sessions, run programs, send text, wait for a result, and read what a terminal shows. It answers in JSON if you like.
>
> YOURS
> Dark and light themes, your own colours and your own keys, set in a form or in one plain text file. No account, no advertising, and nothing is sent to us. The source code is open.
>
> GOOD TO KNOW
> - Programs keep running until you end them, stop RexCee's server or restart the computer. After that your sessions come back, each terminal with a new shell.
> - For other computers, ssh has to be set up on them, with a key.
> - RexCee runs the shells you have, such as PowerShell and Command Prompt. It does not bring its own.

**What's new in this version** (up to 1500), for 1.6.0. It has what 1.4.0 and 1.5.1 brought too, which the Store did not have. Leave it
empty while no version was published.

> - Change a key by pressing it. The settings are on pages, with a search field and many more of them
> - Terminals of another computer beside those of this one. They go on when the connection drops, and connect again
> - A list of files beside a terminal, which shows text, tables, JSON, pictures and what is in archives
> - A right-click on a tab or a terminal shows what you can do with it
> - Write a longer text in peace first, then send it to a terminal
> - Scripts can ask you a question in the window, with "rexcee ask"
> - "rexcee agents" tells coding agents such as Claude Code and Codex how to use RexCee
> - Links and names of files open with Ctrl and a click. Links to other programs ask first
> - RexCee asks before it closes a terminal whose program is at work, and before it pastes several lines
> - Colours from iTerm2, Windows Terminal and others, and a window that lets through what is behind it
> - Several RexCee windows at once, and sessions that move from one to another
> - Administrators can fix settings for all users of a computer

**Product features** (up to 20, each up to 200)

1. Programs keep running when you close the window
2. Sessions, tabs and splits that are there when you return
3. Floating terminals, and one that fills the window for a moment
4. Undo for a terminal, tab or session you closed
5. All commands in one list that you can search
6. Search in what a terminal has shown, and jump between prompts
7. Sessions of your other computers over ssh, connected again after a dropped network
8. A device can be allowed to watch without typing
9. The command "rexcee" for scripts, with JSON answers
10. Dark and light themes, your own colours and keys
11. An icon in the notification area to start, stop and restart the server
12. A form for all settings, and themes of your own
13. Sessions come back after a restart, each with a new shell
14. A list of the ports that your programs listen on
15. Terminals of other computers beside your own, in one window
16. A list of files and a viewer for text, tables, JSON and pictures
17. Keys that you change by pressing them
18. Questions from your scripts, answered in the window
19. A guide for coding agents, so that they can use your terminals
20. Settings that an administrator can fix for all users of a computer

**Screenshots** (PNG, at least 1366 × 768; these are 1920 × 1080, taken on Windows)

| File | Caption |
|---|---|
| `1-splits.png` | One session, three terminals, and all of them stay when you close the window |
| `2-commands.png` | Every command in one list, with its key |
| `3-light.png` | The light theme |

**Search terms** (up to 7): terminal, multiplexer, command line, powershell, ssh terminal, split terminal, sessions

**Copyright**: © 2026, and the name that you want to show. It is optional.

**Additional license terms**: RexCee is open source under the 0BSD license. The licenses of the libraries in it are at
https://github.com/CeeSafe/RexCee/blob/main/LICENSES.txt.

## Age rating

The questionnaire is the publisher's to answer. For RexCee: a utility; no violence, sex, drugs, gambling or purchases; it shares no
location; its users cannot meet or write to each other through it; it is no browser, though programs that run in it may use the internet.

## Submission options

**Why the package needs `runFullTrust`**

> RexCee is a terminal. It starts the shells and command line programs that are installed on the computer, such as PowerShell, in Windows pseudo-consoles, with the rights of the user who runs it. The app container does not allow that. It asks for no administrator rights.

**Notes for certification**

> No account is needed. Open RexCee: it starts a session with PowerShell. Type a command such as "ping -t 127.0.0.1", close the window, and open RexCee again from the Start menu: the command still runs. This is what the app is for. A process of the same package (rexcee_app.exe --server) keeps the terminals in the background, and an icon in the notification area shows it. "Stop Server" in that icon's menu ends it, and "Quit This Icon" removes the icon.
>
> Ctrl+Shift+P opens the list of commands, Ctrl+Shift+D splits to the right. The command "rexcee --help" works in any terminal. Showing other computers is optional and needs ssh set up on both.

## Before it is handed in

- [x] `args` is under MIT as well (https://github.com/CeeSafe/CeeSafeLibs/pull/14).
- [x] LICENSES.txt is pushed, and the package was built with it.
- [x] The privacy policy is pushed, so that its address works.
- [x] Price, markets, support contact and audience are decided.
- [ ] Start at login, and an update while the server runs, are tried with a build from the Store.
