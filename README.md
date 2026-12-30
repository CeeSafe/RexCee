<img src="docs/logo.svg" alt="RexCee" width="360">

# RexCee

A terminal multiplexer in pure CeeSafe. A server keeps the shells; a window and a command line show and steer them, and may
come and go. It is modelled on the behaviour of the Rex app, without any of its code (docs/SPEC.md).

## Install

On macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/CeeSafe/RexCee/main/install.sh | sh
```

On Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/CeeSafe/RexCee/main/install.ps1 | iex
```

The same line again updates it. The script fetches the latest [release](https://github.com/CeeSafe/RexCee/releases) for your computer, compares it
with the release's SHA-256 and installs it for you alone; it never asks for a password. A RexCee that runs goes on until you restart it.

| System | What it runs on | Where it goes |
|---|---|---|
| macOS | 12 or later, with Apple's processor; signed, and notarized by Apple | `RexCee.app` in Applications, `rexcee` in `~/.local/bin` |
| Linux | x64 and arm64 with glibc 2.35 or later (Ubuntu 22.04, Debian 12, Fedora 36); the window needs X11 | `rexcee` and `rexcee_app` in `~/.local/bin`, and the desktop's programs |
| Windows | 64-bit Windows 10 or 11 | `%LOCALAPPDATA%\Programs\RexCee`, the Start menu and your Path |

`REXCEE_VERSION=1.5.0` before `sh` takes that version, `REXCEE_INSTALL=FOLDER` another folder; in PowerShell they are `$env:REXCEE_VERSION` and
`$env:REXCEE_INSTALL`. The files are on the page of releases too, to fetch by hand.

To remove it: on a Mac, `rexcee server uninstall` and `rexcee server stop`, then move the app to the Trash and delete `~/.local/bin/rexcee`; on Linux, the
same two and `rexcee desktop uninstall`, then delete `rexcee` and `rexcee_app` in `~/.local/bin`; on Windows, in Settings → Apps. Your configuration stays.

## Build and use

    cd cli && ceesafec build      # out/rexcee
    cd app && ceesafec build      # out/rexcee_app

For a Mac, `cd pack && ceesafec build && out/rexcee_pack` makes `pack/out/RexCee.app` with both, signed for that Mac.
`deploy` has the scripts that make it ready for other Macs (deploy/README.md).

Either starts a server when none runs. The command line in short:

    rexcee new -n work            # a session
    rexcee run -- make test       # a command in a window of its own
    rexcee split --way right      # beside the focused block
    rexcee send --enter 'ls'      # types into a block
    rexcee capture --trim         # what a block shows
    rexcee wait --text ready --for 30s    # or --quiet 2s, or for its end
    rexcee wait work              # until the session or window of this name is gone
    rexcee capture -s work -w 2 --format html > screen.html
    rexcee run --env STAGE=test --shell none -- ./check
    rexcee run --interactive -- my-tool   # with what only ~/.zshrc or ~/.bashrc sets; not on Windows
    rexcee place logs first --in work     # a window's or a session's place
    rexcee inspect logs           # all about a session, a window or a block
    rexcee clients                # the windows that are connected
    rexcee open https://example.com       # on the computer where the window is; another computer's asks first
    rexcee server log --follow
    rexcee methods window         # what `api` can call, with what it takes; --json for programs
    rexcee api - < steps.json     # [{"method", "params"}, …]; "$1.block" is what the first one answered
    rexcee ask "Which branch?" main next    # asks in the window and prints the answer; no items ask for a text
    git branch --format '%(refname:short)' | rexcee ask --several "Delete which?" -
    rexcee float -- htop          # over the others
    rexcee ports                  # what programs in blocks listen on
    rexcee programs -b web        # what a block runs
    rexcee do split-right find    # what the window's commands do; do --list has their names
    rexcee ls                     # --json has the answer as JSON; events and api always do

What is closed in the window comes back with Undo Close for 15 seconds (`undo-time`), and closing asks first while a program there says that it is at work (`ask-before-closing`). To jump from prompt to prompt, a shell has to mark them:
`eval "$(rexcee marks zsh)"` in `~/.zshrc`, the same for bash, and `rexcee marks powershell | Out-String | Invoke-Expression` in
PowerShell's profile.

On Linux the two programs are all there is; the window needs X11. `deploy/linux/package.sh` builds them from a Mac, with zig as the C compiler.

For 64-bit Windows 10 or 11, from a Mac with [zig](https://ziglang.org) as its C compiler, `cd pack && ceesafec build && out/rexcee_pack windows`
makes `pack/out/windows/RexCee-Setup.exe`. It installs RexCee for the user alone, without an administrator: the window in the Start menu,
the command `rexcee` in the user's Path, and an entry in the system's list of programs, which removes it. Started again it updates; a
server that runs goes on with its sessions. `--quiet` asks nothing, and `--to FOLDER` takes another place. It is not signed, so Windows
warns of a downloaded one. A new block there is PowerShell, or what `REXCEE_SHELL` names.

Session, window and block are numbers, shown as `s2`, `w3` and `b1`, or labels.

| Folder | What |
|---|---|
| model | sessions, windows, blocks and the layout of splits; no input or output |
| config | the configuration file, the commands and their keys, and the themes |
| wire | the socket, its frames, and the system's calls for macOS, Linux and Windows: the only `unsafe` |
| server | the poll loop that keeps the terminals, and its methods |
| cli | `rexcee` |
| app | the window, with CeeUI |
| pack | makes RexCee.app and RexCee-Setup.exe, their icon included |
| tray | the icon in Windows' tray and macOS's menu bar |
| deploy | no package: the scripts that make files for other people |
| icon | RexCee's icon, which the packer and the tray draw |
| setup | the installer for Windows, which is the uninstaller too |

The dependencies are paths: `../ceesafe-editor` with its CeeUI submodule, and `../../CeeSafeLibs`. The server, the command line
and the app use the editor's terminal. **ceesafe-editor is not public yet**, so without access to it only model, config, wire and pack's own code build.

docs/PLAN.md says what is done and what is
next, docs/PROTOCOL.md what goes over the socket, CEESAFE_FINDINGS.md what is missing in CeeSafe.

Tests: `ceesafec test` in each folder, and `cli/tests/live.sh` for a real server with real shells.

## Several windows

⌥⌘N, or "Open Another RexCee Window" in the list of commands, opens one more window with a session of its own, up to five beside the
first. "Show Session in Another RexCee Window" and "Move Window to Another RexCee Window" take what is there along. Closing such a
window ends nothing: its session stays. It closes by itself when its session ends. RexCee runs until the last window is closed.

## Addresses

`rexcee://session/NAME`, `rexcee://window/w3`, `rexcee://block/b1` and `rexcee://quick` show what they name, in the window that is open
or else in a new one. They run, type and close nothing, since any web page can have one opened. RexCee.app and the installer for Windows
have the system open them with RexCee. On Linux this does it, and puts RexCee among the desktop's programs:

```sh
rexcee desktop install      # `uninstall` takes it away again
```

## On a Mac

- **Quick terminal.** `quick-key = ctrl-alt-space` in the configuration names a key that shows and hides a terminal at the top of the
  screen from any program. Its session is called `Quick`. While there is such a key, closing the main window leaves RexCee running; ⌘Q
  quits it. Without a key, and on other systems, `rexcee do quick` and the command "Show or Hide Quick Terminal" do the same. Settings →
  Quick Terminal has its edge and size, whether it hides when another window has the keys, and which of your computers it is on.
  `quick-private = on` asks the system to leave it out of a shared screen and of pictures of the screen; on macOS 15 and later some programs show it all the same.
- **At login.** `rexcee server install` has the server start then, `rexcee server uninstall` no longer. Neither touches the server that
  runs. The command line is in the bundle: `RexCee.app/Contents/MacOS/rexcee`. Move the app before you install, not after.

## Other computers

RexCee has to be on both; `rexcee hosts install` puts it on the other one, or updates it, and so does the button that the window shows when RexCee is
not found there. That computer fetches it from GitHub itself and needs no administrator. A line in the configuration names the other one, as ssh takes it, and how the command line is called there
if a login does not find `rexcee`:

    host laptop = me@laptop.local
    host work = work ~/bin/rexcee
    host pc = me@pc "C:\Tools\rexcee.exe"
    host den = me@den.local,me@den.example.com   # tried in turn, until one leads there

The window's sidebar then has the computers, and every command takes one:

    rexcee --host laptop ls                       # or -H, or --host me@laptop.local
    rexcee -H laptop run -- make test
    rexcee cp notes.txt laptop:                   # and back: rexcee cp laptop:notes.txt .
    rexcee forward laptop 8080                    # its port 8080 here, as long as its window is open
    rexcee forward laptop /tmp/db.sock:/run/db.sock   # a Unix socket; or a port to a socket, and the other way
    rexcee forward --back laptop 3000            # port 3000 of this computer there
    rexcee forward --open laptop 3000            # opens its page in the browser here, until Ctrl+C; --print only tells the address
    rexcee forwards                              # what is forwarded; `rexcee close NUMBER` ends one
    rexcee hosts                                  # those of the configuration
    rexcee hosts add attic me@attic.local         # also change (an address, --rename, --program) and remove
    rexcee hosts check                            # tries all of them at once, or one, and says what is wrong and what to do
    rexcee hosts install attic me@attic.local     # puts RexCee there over ssh, the latest version, and adds the computer

A block of another computer can also stand beside those of this one, in the same window:

    rexcee split --on laptop                      # also with new, run and float
    rexcee run --on work --wait -- make test      # ends as the program there does

In the window that is "Split on Another Computer…" and "New Window on Another Computer…". Its header names the computer, and "Browse Files Beside" lists the
files there. The program runs in the background of the RexCee there. It goes on when the connection breaks, and also when the server here restarts, and
then the block shows it again. Closing the block ends it; if the computer cannot be reached then, it stays, and `rexcee -H laptop ls` lists it.
RexCee has to be there too, 1.4.0 or later. Files dropped on such a block are sent there, and a click on a file's name in it
opens the file beside it, there too.

The system's `ssh` and `scp` do it, with your keys, your `~/.ssh/config` and your known hosts. When ssh asks for something, a password, a code,
a passphrase, or whether you trust a computer that it does not know, the window asks you in the place of the blocks, and shows what the
computer says before the login, with the addresses of pages in it to click. RexCee keeps no password: what you type goes to ssh alone. Only
the computer that shows asks; another one is tried with your keys, and has "log in" beside its name when that is not enough. On Windows and
elsewhere this takes OpenSSH 8.4 or later.

You log in once: commands and windows share a computer's connection, which ends a minute after the last of them. Until then every program of
yours can use it without a password. `share-ssh = off` has each log in by itself. Forwarded ports always do, and Windows's ssh cannot share.

Sessions there go on when the connection ends. The window connects again by itself when the network failed, after a second at first and then
every 30 at the most. It does not when the key is refused, when you were asked and it came to nothing, or when the server there was stopped,
since that would start it.

A device can have a key that opens RexCee and nothing else. Make one there (`ssh-keygen -t ed25519 -f ~/.ssh/rexcee`, and name it with
`IdentityFile` in its `~/.ssh/config`), bring `rexcee.pub` over, and on the computer that is to be reached:

    rexcee pair add tablet rexcee.pub             # shows the key and asks
    rexcee pair add tv rexcee.pub --watch         # may look on, but type and change nothing
    rexcee pair list                              # and remove NAME

Who may type into a terminal has all your rights there; only `--watch` takes them away (docs/PAIRING.md).

## The icon in the tray

On Windows the window puts an icon into the tray, on a Mac into the menu bar. It stays when the window is closed. It shows whether the
server runs and with how many sessions; its menu opens the window and its settings, starts, stops and restarts the server, edits and reloads the
configuration, and has the icon and the server start at login. It asks before it ends sessions. "Quit This Icon" leaves the server as it
is. `tray = off` in the configuration does without it.

On a Mac `dock = off` leaves the menu bar's icon alone: RexCee is then not in the Dock nor in Cmd-Tab, and has no menu at the top of the screen. It
counts only while `tray` is on.

## Configuration

`rexcee config init` writes a file with all that can be set, each line a comment; `rexcee config path` says where it is:
`~/.config/rexcee/config`, on Windows `%APPDATA%\RexCee\config`, or what `REXCEE_CONFIG` names.

    # system, dark or light, or a theme by its name
    theme = system
    dark-theme = Monokai
    light-theme = Solarized Light
    font-size = 14
    shell = /bin/zsh
    key ctrl-shift-x = split-right
    key cmd-w = none
    dark.accent = #ff8800

`rexcee config check` tells what is wrong, with its line; `rexcee config reload` has the server and every window read it again. A
wrong line is passed over, and the others count. `rexcee keys` lists the commands and their keys.

A key is named by the character that it types, or by its place: `key cmd-[KeyQ] = find` is the key right of Tab, also on a French keyboard,
where that types an `a`. The names are those of web pages: `[KeyA]` to `[KeyZ]`, `[Digit0]` to `[Digit9]`, `[Minus]`, `[Equal]`, `[BracketLeft]`,
`[BracketRight]`, `[Backslash]`, `[Semicolon]`, `[Quote]`, `[Backquote]`, `[Comma]`, `[Period]`, `[Slash]`, and `[IntlBackslash]`, `[IntlRo]` and
`[IntlYen]`, which only some keyboards have. The window's menus show what the key types now, and follow when you change the layout. On Linux it is
X11's first layout that counts.

On a company's computers an administrator can fix settings for all users, and turn off other computers and pairing:
docs/ADMINISTRATORS.md. `rexcee config fixed` tells what was fixed.

### Commands of your own

The configuration can have conditions, commands and what is to be done when something happens:

```
command tests "Run the Tests"
  call block.split way: "down", command: ["make", "test"], keep: true
end
key f6 = tests

on blocked
  say last(block.folder) + " waits for you"
end
```

`rexcee do tests` does it from a shell. [docs/CONFIGURATION.md](docs/CONFIGURATION.md) has all of it.

### Coming from another terminal

```
rexcee import ghostty            # prints what its configuration comes to here; also kitty, alacritty, windows-terminal and iterm2
rexcee import ghostty --write    # puts that into RexCee's configuration
```

It takes the font, sizes, colours, the cursor, the shell and how the mouse and the past behave. What it leaves out it lists, keys among them.

### At login, and new versions

`rexcee server install` has the server started at each login, and `rexcee server uninstall` no longer: with launchd on macOS, your own systemd on
Linux, and your part of the registry on Windows. On Linux
`--at-boot` has it start with the computer, before anybody has logged in, by `loginctl enable-linger`, which `uninstall` leaves as it is. Macs and Windows
start it only at login.

In that service on Linux each block has a control group of its own. When memory runs out, the program that took too much ends, and the server and the
other blocks go on; `systemd-cgtop` shows what each block takes. Who installed it before 1.8 gets this by `rexcee server install` once more. A
server that was started in another way has no such groups.

"Look for a New Version" in the window, or `rexcee updates`, asks GitHub for the latest version. With `look-for-updates = day`, or `hour` or `week`, the window does it by itself.
It is off unless you want it, tells you and installs nothing. The Store's RexCee is kept up to date by the Store. `update-channel = preview`, or
`rexcee updates --preview`, also tells of versions that are marked on GitHub as to be tried first.

On a Mac, "New Version" then asks whether to install it, and so does `rexcee updates --install` without asking. With `install-updates = on` the window looks
once a day and fetches it by itself; it takes RexCee.app's place the next time that a server or a window starts while no server runs, so that no program ends for
it. It is off unless you want it. A new version is taken only if Apple notarized it and it has the same makers' signature as the one that you have; an older one
never is. `rexcee server restart` has a running server be the new one.

On a Mac, Finder's menu for a folder has "New RexCee Window Here" under Services, once RexCee.app is in Applications. On Windows the installer
puts it into Explorer's menu, for a folder and for the empty place in one; Windows 11 has it under "Show more options".

A theme of your own is a file `NAME.theme` in the folder `themes` beside the configuration, with a line such as `paper = #1b1030` for each colour.
`rexcee import ghostty FILE --theme "Violet Night"` makes one of another terminal's file (Ghostty, kitty, Alacritty, Windows Terminal, iTerm2's `.itermcolors`); it then stands in the lists of
themes first. "Theme from a File" in the settings does the same, and uses it at once. Of iTerm2 only its colours are read.

### Several computers at once

The window stays connected to every computer that you showed once, or to all from the start with `connect-hosts = on`: the sidebar has a
sign at each where something waits, and you are notified. The menu "Computer" adds and removes them, disconnects, and brings ports here or there.
"New Window in Folder…" and "Write a Path…" list the folders of the computer that shows, and "New Window in a Recent Folder…" those that its
blocks stayed in lately; `recent-folders = off` forgets them. "Write the Path of a File of This Computer…" sends
the file there, up to 64 MB, into a folder that only you can enter, until RexCee's server starts there the next time.

"Write a Longer Text…" (Command-Shift-E, elsewhere Ctrl-Shift-M) opens a field over the terminal where you write several lines before
the program gets any. Return sends them with a Return behind them, Shift-Return makes a new line, and Escape keeps the text for this block
until you come back. Files that you drop there and pictures that you paste go into the text as paths. `write-sends = command-return` has
Return make lines, and Command-Return (elsewhere Ctrl-Return) send.

When a session closes, the one that you used last shows, and "Last Used Session" goes back and forth between two. RexCee opens with the
session that showed last. Going to a session shows the window in it whose program waits for you, unless you have seen that it does.

A secondary click on a terminal or its head, on a window's tab or on a session or window in the sidebar shows what can be done with it: a window
that does not show can be read, muted, renamed, moved and closed there without going to it. When a program in the terminal takes the
mouse, the click there is the program's; the block's head and the sidebar still show their menus.

With the mouse, windows go to another place by their tab or their row in the sidebar: between others, onto a session, or onto a side of a
terminal, where their blocks then are. A block goes by its head to a side of another block, onto its middle to change places with it, onto a
window's tab, or beside the tabs to get a window of its own. Sessions go up and down by their row. A pointer that rests on a tab or a row
shows a card with what is in that window; `window-cards = off` has none.

Files that you drop on a terminal are written there as paths; on another computer they are sent first, in the same way. For a shell at its prompt they go into
its folder, with a number before a name that is taken; `sent-files = apart` keeps them out of it. Those for other programs are kept apart, where
the oldest go once there are more than 2 GB of them (`sent-files-limit`, in megabytes). The computer that gets them decides that. Pasting does it with a picture
from the clipboard, if there is no text in it (macOS and Windows). Links that programs open, such as a login page, open where the window is: `BROWSER` is set
for them on macOS and Linux, and a link from another computer asks first. `links-to-window = off` leaves that alone.

Links in a terminal open with a click while Command is held, or Ctrl on Windows and Linux: addresses, those that programs put behind
words, and files and folders by their names, also with a line behind them (`main.cee:12`). Those of this computer open with the system's program, or with
`clicked-files = beside` in a block; those of another computer in a block there. A link that leads to another
program, such as `ssh://` or `vscode://`, asks first, and so does a file that opening may run. `app-links` and `trusted-links` change that.
A link whose words are an address on another computer than the one it leads to asks as well, and shows where it leads.

The program that has your keys may put text on the clipboard (OSC 52), as editors and tmux do on other computers. When it wants to read
the clipboard, you are asked: `clipboard-write` and `clipboard-read`.

`rexcee clients` lists the windows that are connected, each by its computer's name. `rexcee rename c3 desk` gives one another name for as long as it is
connected, and `rexcee do -C desk …` has that one do something.

Programs take RexCee for `xterm-256color`, which every computer knows. `rexcee terminfo --install` makes `xterm-rexcee` known, which says exactly
what RexCee can, and `rexcee terminfo --install --host laptop` does so there, for when you use ssh from a terminal. With
`terminal-type = xterm-rexcee` new terminals say so; where it is not known they go on as before.

`ssh-agent-for = laptop` lets programs on that computer use the keys of your ssh agent while the window is connected. It is off for all others: whoever
rules such a computer can log in elsewhere as you in that time. `ssh-agent = ~/.agent/agent.sock` chooses another agent than the system's, such as a
password manager's, for RexCee's own connections and for your terminals. Not on Windows, where ssh has its own way to choose one.

### What programs are doing

Programs can say that they are working, wait for you, failed or are done, with the
[Program Status Protocol](https://superlogical.com/rex/docs/build/program-status) (OSC 7501); several coding agents and tools do. The sidebar lists
them, the most urgent first, and each window has a sign: `…`, `?`, `!` or `✓`. A script says it with `rexcee report`:

```sh
rexcee report working "Syncing photos" --progress 40
rsync -a ~/Photos backup:/photos && rexcee report done "Photos synced" || rexcee report error "rsync failed"
rexcee activity                                 # the list, also with --json
rexcee wait -b tests --state done --for 10m     # wait for what a program says
rexcee mute tests                               # hear nothing of that window; --off to hear it again
```

`notices-for`, `sounds-for` and `badge-for` choose for which states you get a notification, a sound and a number at the icon in the Dock or at the taskbar's button on Windows,
and `signs-for` which show on tabs. While a program waits for you or has failed, its tab says what it told instead of the title; `tab-messages = off`
leaves the title. "Filter Sidebar"
finds windows by name or folder, a click on the arrow folds a session, and `windows-in` lists windows in the tabs, the sidebar or both.
`tab-bar = hover` and `block-headers = hover` hide the bar with the tabs and the lines above blocks until the pointer is there, and
`tab-bar = several` does so only while a session has a single window. `text-at = bottom` has a terminal that is not full yet show its text at the bottom, and
`window-icons = on` gives each window a sign for its program. The block with the keys has an edge with `active-edge = on`, whose
colour and width are yours to choose. `window-opacity = 85` lets through what is behind the window, on macOS and Windows; its text
fades with it.

### In the background

```sh
rexcee run --background --label build -- make   # in no window; also with --wait
rexcee background -b build                      # takes a block out of its window; its program goes on
rexcee bring build                              # gives it a window
```

The sidebar tells how many there are, and a click lists them. They can be read, typed to and waited for as others can, but do not come back after
a restart of the server.

### After a restart

When the server starts again, after `rexcee server stop`, an update or a restart of the computer, its sessions come back: windows, layout,
names, folders and what the blocks showed, each with a new shell: the one that the block was opened with (`--shell`), if it is still there. No program is started again. For this the server keeps what your terminals
show in a folder beside its socket that you alone may enter; passwords that a program shows are in it too. `keep-sessions = layout` keeps
the sessions without that, `keep-sessions = nothing` keeps nothing and removes what was kept. `rexcee server stop --forget` ends all for good.

Programs are not started again by themselves. Some tell their terminal how they start again, by the
[Program Resume Protocol](https://superlogical.com/rex/docs/build/program-resume) (OSC 7577). After a restart the block's new shell shows what ran
there and has `rexcee again` at its prompt: Enter starts it, in its folder. No shell reads the program's words, a report counts only from a
program of that block, with a secret that the block alone was given, and it is forgotten when the program ends. Programs of `root` and of a
server that `root` runs cannot leave one.

Any other program, or a script around it, can give a command as well, which counts more than what the program says:

```sh
rexcee resume -- my-tool --continue 1234    # inside the program: forgotten when it ends
rexcee resume --stay -b dev -- npm run dev  # for a block, whatever runs there, until --clear
rexcee resume -b dev                        # show it
```

After a restart the block's new shell has the command at its prompt, and Enter runs it. `resume-programs = always` runs it at once, and
`never` leaves it out, for both kinds; blocks opened under it give their programs no secret either. A command that you give at the prompt stays like one with `--stay`, which Windows always needs.

Rules in the configuration say what holds for some programs instead:

```
again claude = never
again claude = always in ~/code "~/My Work" without --model=
again npm run dev = ask
again htop * = always
```

A rule is for all commands that begin with its words; the one with the most words counts, and one with folders counts only in these. Options after
`without` do not come back, and `=` after one means that it has a value. A program that does not say itself how it starts again is noticed when a
rule has all its words, or ends with `*`; it is started again as you started it, so give no such rule to one that is not to do its work twice. A
part of a line such as `a | b` is not noticed, and on Windows no program is.

`rexcee server restart`, or "Restart the Server" among the window's commands, starts it anew, as after an update: all programs in blocks end. From
one of its own blocks it works too, and with `--host` for another computer.

### Ports and programs

"Ports That Programs Listen On" lists those of all blocks: Return opens one in the browser, and one of another computer is brought here first. "Open to others"
means that other computers may reach it. "Programs in the Block" lists what runs there; Return copies a process's number.

### When something does not work

`rexcee diagnose`, or "Copy What Helps to Find a Fault", tells the versions, which settings are not the usual ones and which lines of the configuration are
wrong. No name, folder, address, value or command of yours is in it, so that it can go into a report.

### Coding agents

`rexcee guide` prints how an agent runs programs in blocks, reads them and waits for them. So that agents find it by themselves:

```sh
rexcee agents install             # for those that are on this computer; also "Tell Coding Agents How to Use RexCee"
rexcee agents                     # how it stands; changes nothing
rexcee agents remove              # takes away what RexCee has put there, and nothing else
rexcee agents install --project   # for all who work on the project in this folder
rexcee agents install --name-sessions on   # they also name their session after the task; `off` ends that
```

Claude Code gets a skill in `~/.claude/skills` (or below `CLAUDE_CONFIG_DIR`); Codex, OpenCode, Pi and Antigravity share the one in
`~/.agents/skills`. It is a short text that sends the agent to `rexcee guide`, so it stays right when RexCee is updated. `--agent NAME`
takes one alone, `--dry-run` only says what would be done, and a skill called `rexcee` that is not ours stays unless you give `--force`.

Claude Code and Codex also get a command for the beginning of a session, in `settings.json` and `hooks.json`; all else in these files keeps
its value and order. It tells the agent which block it is in, and leaves the command that resumes the session: after a restart of the server
it stands at the block's prompt, as with `rexcee resume`. Options that you started the agent with are not in it. Codex runs it only once you
have allowed it there with `/hooks`.

With `--name-sessions on` an agent is asked to name RexCee's session once it knows its task. Claude Code and Codex are asked only while the
session is called `session-` and a number, so that a name of yours stays. Without the option each agent keeps what it has, and a new one does as
the others.

`rexcee guide --into FOLDER` writes the whole guide into any other folder of skills.

### Settings

"Settings" at the window's upper right (⌘, or Ctrl+comma) opens a form with all 101 of them, on pages: general, appearance, terminal,
windows, quick terminal, notifications, links and clipboard, sessions, computers, keys, colours, and the file. On a Mac the menu "Settings"
opens each page; everywhere the list of commands does ("Settings: Terminal"). The field at the top finds a setting or a command by its name, and a
command by what it belongs to or by its keys, such as `ctrl shift d`.

- Each value has a control that takes only what it may be. What is wrong is said beside it, and not written.
- A change counts at once, in all windows. "Undo" takes back one after another, and "Usual" gives a single value back.
- Keys: choose a command, then press its keys; they count at once. RexCee's own keys do nothing meanwhile, but those that the system keeps for
  itself cannot be pressed. You can also choose them by buttons. Keys that do something else are taken over only by "Take Them Over".
- Fonts: the installed ones for code are in a list, as far as their files' names tell; any other goes in by its name or file.
- Notifications: for each state of a program, whether it shows on tabs, notifies, sounds, and counts in the Dock or at the taskbar's button.
- Before several lines are pasted into a program that would run each at once, RexCee asks, and lets you change them first. `ask-before-paste = never` has it as before.
- Spaces and line ends at the end of what you paste are left out, so that a pasted command waits for Return. `paste-trims = off` pastes them too.
- A text counts at Return, or when you leave the field. Escape leaves it as it was.

All of it is in one text file, of which "The File" shows the place and what is wrong in it. There you can also set everything back to
how it came, computers, keys and own commands too; what you had stays beside it, as `config.saved-1`. The form changes only the lines that it has to: your
comments, conditions and own commands stay. The file from before the last change is beside it, as `config.before`. You can change the
file by hand as well, and for conditions, modes and commands of your own you have to ([docs/CONFIGURATION.md](docs/CONFIGURATION.md)). The window
sees that within a second while it is used. A font counts once the window is opened anew.

In the lists that commands open, Ctrl+J and Ctrl+K go down and up as the arrows do, unless `list-keys = off`.

### Copy mode

⇧⌘C, or Ctrl+Shift+X, gives a block's text a caret of its own, which the keys alone move, through the past too:

| Keys | |
|---|---|
| arrows or `h j k l`, `w b e` | a character or a row; a word |
| `0 $`, `g G` | the ends of the line, of the text |
| `%` | to the other one of a pair of brackets |
| Ctrl+D, Ctrl+U; Page Down, Page Up | half a page; a page |
| `f`, `t` and a character, then `;` `,` | to that character in the line, or up to it; `F` and `T` go back; again, and the other way |
| `v`, `V`, `r`, `o` | select signs, whole lines, or a rectangle (also Ctrl+V); go to the selection's other end |
| `/`, `?`, then `n N` | find down or up; the next one, the one before |
| `y` or Return | copy what is selected, else the line, and leave |
| `Y` | copy to the end of the line, and leave |
| Escape or `q` | leave |

A number before a key repeats it: `5j`.

### Keys that follow one another

    key ctrl-b c = window-new
    key ctrl-b w x = window-close
    key ctrl-b r = mode size
    mode size left = widen-left
    mode size right = widen-right

After Ctrl+B the window lists what may follow; `key-hints = off` leaves the list out. A mode's keys count until Escape, or until the key
that led to it. A key that begins others does nothing by itself.

### Keys with something after their command

    key cmd-alt-up = scroll -5
    key f5 = send-text "git status"
    key f6 = send-key ctrl-c up enter
    key f7 = use-theme Abyss
    key f8 = greet name=you

`send-text` does not press Return: `send-key enter` does. After a command of your own come its values, which it has as `args.name`. `rexcee do 'scroll -5'` does
the same from a shell.

### Files

`rexcee files` lists a folder and goes through it with the keys or the mouse; "Browse Files Beside" opens it beside a block. Enter on a file shows it in a
block beside the list, and the next file in that same block. `/` filters by name, `r` renames, `y` copies the path, `g` goes to a folder, and `?` lists all keys.
Files that are dropped on the list are copied into the folder once you say so. Nothing is ever replaced or deleted.

Which program opens which kind of file, in the list and with a click, lines of the configuration say. The first that fits counts:

    open .md .txt = less
    open .png .jpg = system
    open Makefile = vim {}
    open folder = files

`view` and `files` are RexCee's own, `system` is the system's program, and any other runs in a block beside, with the path for `{}` or at its end.
`rexcee split --open FILE` opens one that way too, as `new`, `run` and `float` do.

`rexcee view FILE` shows text, JSON with a line for each value, CSV and TSV as tables, pictures (PNG, JPEG, GIF, BMP), any file's bytes, and what is in a folder, or in a
zip, tar or tar.gz file. Tab goes through the ways to see it, `/` finds, and a file that changes is read again. Pictures are drawn with coloured cells, so that they
are coarse. Both are programs of the terminal: they work in any other one too, and on another computer over ssh. After a restart of the server their command stands at the prompt.

Their keys are yours to choose, and scripts and agents can have them do the same by name:

    files-key x = above              # in the configuration; none for a key that is to do nothing
    view-key d = page-down
    rexcee act --list                # all that they do, with the keys
    rexcee act -b b3 go-to ~/code    # in the list of files in b3
    rexcee act -b b3                 # what b3 can do, and which folder or file it shows

### Floating blocks

The "–" on a floating block puts it away: its program runs on, and its name waits at the window's lower right, where a click brings it back. "Put Floating
Blocks Away or Show Them" does that with all of a window, and "Put Floating Block Behind Others" changes their order.

### Themes

"Theme" at the window's upper right, or "Choose Theme" among its commands, lists them: the window shows each as Up and Down go through them, Return keeps one in the
configuration file, Escape leaves all as it was. `rexcee themes` lists them too. `theme` names one that always shows; while it is
`system`, `dark-theme` and `light-theme` are used by how the system looks. Single colours such as `dark.accent` go over any theme.

Besides RexCee's own dark and light one there are Visual Studio Code's: Abyss, Dark 2026, Dark Modern, Dark+, Kimbie Dark, Monokai,
Monokai Dimmed, Red, Solarized Dark, Tomorrow Night Blue and Dark High Contrast; Light 2026, Light Modern, Light+, Quiet Light,
Solarized Light and Light High Contrast. The terminal has their colours too.

For completion, `eval "$(rexcee completion zsh)"` in `~/.zshrc` after `compinit`, the same for bash, `rexcee completion fish | source`,
`rexcee completion powershell | Out-String | Invoke-Expression`, and for Nushell
`mkdir ($nu.user-autoload-dirs | first)`, then `rexcee completion nushell | save -f ($nu.user-autoload-dirs | first | path join rexcee.nu)`.

## License

[0BSD](LICENSE): do with it what you like, without conditions. That is for the code in this repository. The libraries that are built
into the programs keep their own licenses, which ask that their notices go along: [LICENSES.txt](LICENSES.txt) has them, and every
package carries it.
