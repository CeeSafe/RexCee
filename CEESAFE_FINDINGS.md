# Findings in CeeSafe and its libraries

What building RexCee ran into. ceesafec 0.95.131 on macOS (arm64) unless an entry says otherwise. **Bug**: it does not do what
it says. **Gap**: something is missing. **Papercut**: it works, but costs time. Each entry says what RexCee does instead.

| # | Where | Kind | What | State |
|---|---|---|---|---|
| 1 | ceesafec | Gap | One C function cannot be declared with a different type on each system | worked around |
| 2 | ceesafec | Gap | A C constant that only one system has cannot be imported | worked around |
| 3 | ceesafec agents | Papercut | Refuses a root that holds several packages, and prints the whole usage | worked around |
| 4 | lib/std | Gap | No pseudo-terminals, and no wait on several descriptors for code that is not async | own code |
| 5 | code_terminal | Gap | A terminal's state cannot be handed to another one | partly worked around |
| 6 | ceeui_desktop | Gap | An app under `runApp` cannot see keys with Control, which a terminal needs | worked around |
| 7 | lib/std window script | Gap | A scripted key has no modifiers | tested otherwise |
| 8 | lib/std window script | Papercut | A mistake in the script is reported as "the system refused" | |
| 9 | ceesafec, code_terminal | Papercut | A path dependency with its own submodule decides where CeeUI comes from | worked around |
| 10 | CeeUI | Papercut | A text field that a click opens loses the keys to the same click | worked around |
| 11 | ceesafec | Papercut | `cfg(...)` only as the condition of an `if` statement | worked around |
| 12 | lib/std, Windows | Bug | A program started with `ChildOptions.quiet()` still inherits the parent's streams | worked around |
| 13 | ceesafec | Gap | One package cannot have sources, C types or C constants for one system | worked around |
| 14 | ceesafec check | Papercut | `--target` does not find C declarations that fail to compile for that system | build instead |

## Looked at again on 31 December 2026

With ceesafec 0.95.140, CeeUI 0.13.0 and the terminal of CeeSafe's editor as of that day. "Tried" means by a small program; the others were
read in the sources and the documentation. RexCee still has all of its workarounds.

| State | Findings |
|---|---|
| Fixed, tried | 1, 2, 3, 7, 8, 9, 20, 39, 44 |
| Fixed, read | 14 (the help says it), 26, 28 |
| In part | 6 (`takeKeys`), 13 (conditions on C items, tried; no sources for one system), 21 and 29 (ceeui-pack puts an icon into a Mac's app, and an icon, a name and a version into a Windows program; no second program, address scheme or signing for others), 34 (`Ui.roomLeft`) |
| Open | 4, 5, 10, 11, 12, 15, 16, 18, 19, 22, 23, 24, 25, 27, 30, 31, 32, 33, 35, 36, 37, 38, 40, 41, 42, 43, 45 |
| No gap | 17 |

How to use 1: one `extern` block, and in it two names of one's own, each with its `@cfg` and `@cname("poll")`. For 9: `[patch]` in the
app's ceesafe.toml.

## 1. One C function cannot have a type for each system

`poll`'s count is `nfds_t`: `unsigned int` on macOS and `unsigned long` on Linux. Two declarations under opposite `@cfg`
conditions are refused, though no build has both:

```ceesafe
extern "C" {
    @cfg("target.linux")
    fn poll(entries: *mut pollfd, count: usize, timeout: i32) -> i32;
    @cfg("!target.linux")
    fn poll(entries: *mut pollfd, count: u32, timeout: i32) -> i32;
}
```

`error[N0201]: 'poll' is already defined`. With two CeeSafe names and `@cname("poll")` on each it is N0201 again: "the C name
'poll' … is already used by another C function or export". ceessh has a C file for this (`ceessh_poll` in unix/c/system.c).

Wanted: declarations whose `@cfg` conditions exclude each other do not clash.
Instead: `ppoll` on Linux, `poll` on macOS (wire/src/system.cee). On Windows `socket`, `bind`, `listen`, `connect` and `accept`
have other types too, and are found with `GetProcAddress` (wire/src/windows.cee).

## 2. A C constant of one system only

`SYS_ppoll` exists on Linux alone. `@cfg` on a constant is N0290; so is a constant in an `extern` block under `@cfg` ("imports
C functions and statics only", ADR 0179); and without a condition the C compiler fails on macOS with `use of undeclared
identifier 'SYS_ppoll'`, also when only code under `cfg("target.linux")` uses it.

Wanted: `@cfg` on constants, or constants that are checked only in builds that use them.
Instead: numbers in CeeSafe, chosen with `cfg` (wire/src/system.cee).

## 3. `ceesafec agents` in a root with several packages

CeeUI, ceesafe-editor and RexCee keep AGENTS.md, CLAUDE.md and .mcp.json in a root without a ceesafe.toml. `ceesafec agents --agent
claude` there writes nothing and prints the general usage, whose end is all one sees.

Wanted: it writes the files in the directory it is run in, or says in one line that it needs a package.
Instead: `ceesafec new` in a temporary directory, and the three files copied.

## 4. Pseudo-terminals and waiting in lib/std

`Process.spawn` gives pipes only. A program that shows terminals needs `posix_openpt`, `fork`, `setsid` and `TIOCSCTTY`, and so
its own `unsafe`; ceessh, ceesafe-editor and now RexCee each have a copy, two of them with C files. Nor is there a wait on
several descriptors outside async code.

Wanted: a `Pty` in lib/std, or one shared package under CeeSafeLibs. wire/src/system.cee is without C and could be its start.

## 5. A terminal cannot be handed on

A multiplexer keeps the terminal in one process and shows it in another. `recording()` gives the text with its colours, but not
where the caret is, the empty rows below the text, the modes a program set (application keys, bracketed paste, mouse), or the
alternate screen. The caret has no public position either; it can only be read out of `describe()`.

Wanted: `fn snapshot(borrow this) -> Vector<u8>`, bytes that bring a new terminal of the same size to the same state.
Instead: server/src/picture.cee, and a change of size there and back for programs that fill the screen.

## 6. Keys with Control under `runApp`

The Ui drops a key with Control that is bound anywhere, and a frame can only ask for actions by name. `TerminalView.pressControl`
therefore wants the keys before the Ui has them, which needs a `Platform` of one's own around the window's, as the editor has
(app/src/keyed.cee), and so a loop of one's own instead of `runApp`.

Since then `WindowApp.takesKey` and `Platform.takeKeys` are there; app/src/pressing.cee uses the latter, and the bindings below could go.

Wanted: the view takes them itself, for which the Ui would have to show a frame its keystrokes; or a hook in `WindowApp`.
Instead: 30 bindings in the key context "terminal", one for each byte (app/src/commands.cee). Control with `_` is not among them.

## 7. A scripted key has no modifiers

In a `CEESAFE_WINDOW_SCRIPT`, `down`, `up`, `click` and `wheel` take modifiers (ADR 0429), but `key`, `keydown` and `keyup` do not, and
there are no names for the modifier keys. No shortcut can be tested through a real window.

Wanted: `key:NAME,M`, with M as for `click`.
Instead: app/tests/keys_test.cee has a `Platform` that gives keystrokes.

## 8. A mistake in a window script

With `keydown:control` in the script, which is no key name, the program ends with "cannot open a window: the system refused". The
same script without that item runs. Nothing names the script or the item.

Wanted: one line on standard error with the item that was not understood.

## 9. CeeUI from two places

`code_terminal` depends on `../CeeUI/ceeui`, the editor's submodule. An app that takes CeeUI from its own checkout gets `N0326`. The
message is right and clear, but the only ways out are to use the submodule's copy or to change the library.

Wanted: a way for the app to say which source wins, as a `[patch]` or `[override]` in ceesafe.toml.
Instead: app/ceesafe.toml takes every CeeUI package from ../../ceesafe-editor/CeeUI.

## 10. A text field opened by a click

A button that opens a field and calls `setFocus` for it: the button acts when the click ends, the field is drawn in that same frame,
sees a release outside of itself and calls `leaveFocus`. The field shows without the keys, and what is typed is lost.

Wanted: a field ignores the release in the frame in which it is given the focus, or in which it first shows.
Instead: `setFocus` once more after the field is drawn (app/src/draw.cee).

## 11. `cfg` in expressions

`let mac = cfg("target.macos");` and `if (cfg(…)) a else b` as a value are refused.

Wanted: `cfg` as a constant `bool`.
Instead: a function with an `if` statement that returns.

## 12. A quiet child holds its parent's streams on Windows

`rexcee new` starts the server with `Process.spawn(…, ChildOptions.quiet())` and ends. In PowerShell `$s = rexcee new` then never
returns, since the server still holds the pipe that `rexcee` had as its output, and PowerShell reads until all its writers are gone.
The runtime calls `CreateProcessW` with `bInheritHandles` TRUE, which passes on every inheritable handle, not only the child's three.
Unix closes the parent's by `dup2`, so it works there.

Wanted: `PROC_THREAD_ATTRIBUTE_HANDLE_LIST` with the child's three streams, as ceessh does (windows/src/session.cee).
Instead: the program's own streams are made not inheritable first (`windowsKeepStreams` in wire/src/windows.cee).

## 13. No per-system parts in one package

`[target.windows]` takes `links`, `lib-dirs` and `include-dirs`, but no sources and no dependencies. A block under `@cfg` cannot have
types or constants, and one without it includes its headers everywhere, so `sys/un.h` ends the build on Windows. What is left is to
write every constant as a number and to declare types by a header that all systems have. Struct tags such as `_STARTUPINFOW` are
refused too (N0292), so a type of windows.h can be named only with `@ctype` in a block that includes windows.h.

Wanted: `[target.windows] sources = […]`, or whole files under a condition.
Instead: wire/src/windows.cee, whose functions are there in all builds and do nothing in most.

## 14. `check --target` and C

`ceesafec check --target linux` was clean while the C compiler refused the build: `struct winsize` was declared by a header that does
not define it, which C takes for a new type in each prototype. `check --target windows` was clean for a package that called `fork`.

Wanted: a word in the help and the guide that only a build checks the C side.
Instead: builds for each system with `zig cc` as the compiler.

## 15. A terminal's recording has no prompts

`Terminal.recording` leaves out where commands begin and how they ended, and `standingAt` and `commandBeside` are not public. A
terminal that is given the recording shows the same text, but `TerminalView.toCommand` finds nothing in it.

Wanted: `recording` writes the signs (OSC 133 B, C and D) with the rows that have them.
Instead: nothing; prompt jumps begin with what is written after a window shows a block.

## 16. A terminal does not tell of notices

`OSC 9 ; text` and `OSC 777 ; notify ; title ; text` are passed over, though `bells` counts the bell.

Wanted: `takeNotices()` beside `takeSigns()`.
Instead: server/src/notices.cee reads the same bytes a second time.

## 17. A scripted window is the focused one unless told otherwise (no gap)

The script grammar has `focus:0|1`; this entry said wrongly that it has not. The tests here still use a `Platform` of their own whose
`windowFocused` is false.

## 18. `File.status` on Windows

It gives `Unsupported` there, as its documentation says, but `File.status(path).isErr()` as "nothing is there" compiles for Windows and
is always true. A configuration file was silently passed over for that.

Wanted: `File.status` on Windows, or a warning when a package is built for a system where a function it calls never works.
Instead: `File.kind`, which works on all.

## 19. `args` has no completion

A `Command` cannot be asked for its options, arguments and subcommands, so completion has nothing to read them from.

Wanted: these as public, or `command.complete(words)`.
Instead: cli/src/completion.cee reads the text of `--help`, made very wide with `setWidth`.

## 20. `==` with an optional enum without a payload

With `enum Place { Session(String), Quick }`, `placeOf(x) == Some(Place.Quick)` is N0243, "a temporary value is dropped at the end of
this statement while still borrowed", though `placeOf(x) == Some(Place.Session(String.from("a")))` on the line before compiles.

Wanted: both compile.
Instead: `placeOf(x) is Some(Place.Quick)`.

## 21. ceeui-pack makes a plain Mac app only

`--icon` is for the phones, there is no way to name an address scheme or a second program for the bundle, and on a Mac it signs only
for that Mac (`--identity` is not looked at).

Wanted: these for the target `macos`.
Instead: the package `pack` here, which draws the icon and writes the `.icns` itself.

## 22. A window of a program started in the background says that it has the focus

After `open -g`, `windowFocused` is true until the window has had the focus once and lost it. A notice was then taken as seen.

Wanted: the window's real state at its start.
Instead: `isFront()` in wire/src/mac.cee asks the system too.

## 23. What macOS tells an app and lib/std does not

There is no key that is caught in every program, no opened address (`kAEGetURL`), no click on the Dock's icon while the window is
hidden, and no way to give the keys back to the program that had them. `Window.setVisible(true)` does not always bring a program to
the front either: when a global key was pressed in another one, the window showed and the keys stayed where they were.

Wanted: a `Hotkey`, a `WindowAppEvent` for an address and for a click on the icon, and `setVisible` that takes the keys.
Instead: wire/src/mac.cee, with Carbon's C functions. Those for the front program are deprecated.

## 24. A `Box` cannot hold a `Pane`

A `Pane` borrows its memory, and "a 'Box' cannot hold a reference or slice in v0" (N0246). Two panes made with `.ok() ?? { … }` took 349 KiB
of stack (N0406).

Wanted: a `Pane` that is small, its large parts in the memory it is given.
Instead: `let Ok(var pane) = … else { … };`, which makes fewer copies.

## 25. There is no SSH client

ceessh is a server only, and no other package of CeeSafe's speaks the client's side.

Wanted: a client on ceessh's protocol library: keys and agent, known hosts, a channel with its streams, port forwarding.
Instead: the system's `ssh` and `scp`, started as programs (wire/src/remote.cee), which also leaves keys and passwords to them.

## 26. A console program that a windowed one starts opens a console on Windows

`Process.spawn` has no choice for it (`CREATE_NO_WINDOW`), so `ssh` from the app would show a black window as long as it runs.

Wanted: `ChildOptions.hidden()`, or that as the usual for a program built with `windowed = true`.
Instead: wire/src/windows.cee gives the app a console that nobody sees, which its children share.

## 27. A started program cannot leave its Windows job

Microsoft's sshd ends all that a login started when the login ends. Its job lets programs leave (`CREATE_BREAKAWAY_FROM_JOB`), but
`Process.spawn` cannot ask for that, so a server started over ssh was gone a moment later.

Wanted: a choice in `ChildOptions` for a program that is to outlive this one.
Instead: `windowsStartFree` in wire/src/windows.cee.

## 28. A window on Windows has no icon of its own

The runtime gives each window the system's icon for any program (`IDI_APPLICATION`), also when the program carries one. `Window` has no
way to set it.

Wanted: the program's first icon, if it has one.
Instead: `showOwnIcon` in wire/src/windows.cee.

## 29. A program for Windows cannot be given an icon, a version or a manifest

`ceesafec build` takes `.c` files but no `.res`, and the manifest has no keys for what a Windows program says of itself. `--cc` takes one
program without arguments, so libraries for a cross-build cannot be added either. ceeui-pack does not make anything for Windows.

Wanted: `icon`, `version` and `resources` under `[target.windows]`, and a `--link-arg`.
Instead: the package `pack` writes a `.res` and a script around `zig cc` that adds it.

## 30. The registry, shortcuts and message boxes

lib/std has none of them, and an installer needs all three.

Wanted: a library of CeeSafe's for the registry and shell links.
Instead: `settingOf`, `setSetting`, `makeShortcut` and `askUser` in wire/src/windows.cee.

## 31. No icon in the tray on Linux

`StatusItem.create` is `Unsupported` there. Most desktops show icons of the StatusNotifierItem protocol, which goes over D-Bus.

Wanted: `StatusItem` over that protocol, and `Unsupported` only where no desktop listens.
Instead: RexCee has no icon on Linux.

## 32. The terminal shows no place on an empty line

`TerminalView.showFound` marks the cells from a place's first to its last. `Terminal.placeIn` puts a line break behind the row's last cell, so
that the caret of a copy mode on an empty line, or a selected empty line, shows nothing.

Wanted: a caret that the view's owner may set, or a place's line break shown as one cell.
Instead: the caret of RexCee's copy mode is out of sight on empty lines.

## 33. A pane takes all of its memory at the start

`Pane.create` writes to the whole room of its `Ui`, 3 KiB for each element that a frame may ever have, and to a copy of the largest frame
(`framePixels`, 2880 x 1800). With RexCee's 24576 elements a window took about 100 MB before it showed anything. The room cannot be
given back when a window closes, since a `FixedBufferAllocator` frees nothing.

Wanted: a `Ui` that touches its room only as frames need it, and `framePixels` that grow.
Instead: the windows beside the first have half the elements, and a window's place is used again by the next.

## 34. A frame with too many elements ends the app

`Ui.endFrame` fails when a frame has more elements than its capacity, and `Pane.end` is then false, which `runApp` takes for the end. The
terminal draws up to 5000 elements each, so that some full ones with a colour in every cell are enough.

Wanted: a frame that leaves out what does not fit, and says so.
Instead: RexCee's loop goes on, and draws the block with the keys alone for two seconds.

## 35. On Windows a picture that is being read ends the app

With `CEESAFE_WINDOW_DUMP` a window writes its picture with every frame. When another program reads the file without letting others write, as
`Copy-Item` does, that frame cannot be written, `Pane.draw` is false, and `runApp` takes that for the end.

Wanted: a frame that is not written to the file, and a window that goes on; or a file that is written beside it and then renamed.
Instead: `app/tests/window.ps1` opens the picture so that it can be written meanwhile.

## 36. A window's pixels are always shown as opaque

`Window.present` and `presentChanged` set every pixel's alpha to 255 on macOS, unless a `VideoView` or a call's video is under them. A program can make
its NSWindow clear through `Window.nativeHandle`, and CeeUI's raster keeps the alpha, but what is behind then shows only at the title bar:
elsewhere a background with an alpha of 60% comes out as 60% over black.

Wanted: a `WindowStyle`, or a call, that has the window show its pixels with their alpha.
Instead: RexCee's `window-opacity` fades the whole window, the text with it, with `setAlphaValue:` and `SetLayeredWindowAttributes`.

## 37. The terminal does not tell the colours of its cells

`TerminalView` paints a cell's background only within the grid. `Terminal` gives text, but no cell's colours, so that who draws the space
around the view cannot go on with the colour of a full-screen program there, and an edge in the theme's colour stays around it.

Wanted: a cell's colours by row and column, or a view that paints its own padding.
Instead: nothing; the edge has the theme's colour.

## 38. The terminal shows no pictures

`code_terminal` knows none of the ways in which programs send pictures: Kitty's, iTerm2's or sixel. `rexcee view` draws one with half blocks in 24-bit
colours, two pixels to a cell.

Wanted: one of them, Kitty's best, with the picture's pixels drawn over the cells.
Instead: half blocks.

## 39. No word of the terminal's size

`ProcessSignals` leaves out SIGWINCH, and `Console` neither gives keys one by one nor the terminal's size. A program that fills the terminal has to
declare `tcsetattr`, `ioctl` and `signal`, and on Windows the console's functions.

Wanted: a raw mode, the size, and its changes, in lib/std.
Instead: `wire/src/screen.cee`, with its `unsafe` in system.cee and windows.cee.

## 40. A terminal that is written down loses where its links lead

`Terminal`'s recording has the text and its colours, but not the addresses that programs gave with OSC 8. A window that comes to a session later
shows the words of such a link and nothing behind them, until the program writes them again.

Wanted: `ESC ]8;;ADDRESS` around those cells in the recording.
Instead: nothing. Words that are an address themselves still lead there.

## 41. The colours from 16 to 255 are the same in every theme

`TerminalShades.colors` has the first sixteen; the others are xterm's, by a function in view.cee that nobody can replace. So a theme cannot
bring a cube and greys that fit its own colours, and a program that asks for them stands out in a light theme.

Wanted: all 256 in `TerminalShades`, the later ones as now unless they are given.
Instead: nothing; `contrast` keeps such text readable.

## 42. Nobody can change the colours that a program gives its text

`TerminalView` draws a colour that a program gave as red, green and blue as it is, but for `contrast`. A setting that has all text in the
theme's own sixteen colours, as other terminals have one, cannot be made outside of it.

Wanted: a switch that takes the nearest of `TerminalShades.colors` for each.
Instead: nothing.

## 43. An owner of a terminal cannot ask where the caret is

`Terminal` keeps the caret's row and column to itself. Only `describe`, which writes down the whole terminal for a test, ends with them.

Wanted: `caretRow` and `caretColumn`.
Instead: for `text-at = bottom`, `emptyBelow` in app/src/app.cee reads the end of `describe`, once for each change and only until the terminal is full.

## 44. A Mac is not known to be no Windows

A function declared under `@cfg("!target.windows")` is refused inside `if (cfg("target.macos"))` (N0350), though no target is both.

Wanted: that the system targets exclude each other in this check.
Instead: `openPipe` in wire/src/system.cee, which has the wider condition around the call.

## 45. No touches on desktop systems

`Window.setTouches` is false on Windows and Linux (ADR 0155), whose computers may have touch screens. What a finger does there is what the system makes
of it for a program that knows of none, which a program can neither ask nor change, so a terminal cannot be scrolled with a finger for sure.

Wanted: `WM_POINTER` on Windows, `wl_touch` and XInput 2 on Linux.
Instead: nothing. It was not tried on such a screen.
