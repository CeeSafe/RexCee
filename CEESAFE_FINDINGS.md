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
Instead: `ppoll` on Linux, `poll` elsewhere (wire/src/system.cee).

## 2. A C constant of one system only

`SYS_ppoll` exists on Linux alone. `@cfg` on a constant is N0290; so is a constant in an `extern` block under `@cfg` ("imports
C functions and statics only", ADR 0179); and without a condition the C compiler fails on macOS with `use of undeclared
identifier 'SYS_ppoll'`, also when only code under `cfg("target.linux")` uses it.

Wanted: `@cfg` on constants, or constants that are checked only in builds that use them.
Instead: the function of the C library, not the system call.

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
