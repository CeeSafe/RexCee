# The configuration

`rexcee config path` prints where the file is, `rexcee config init` writes one with every setting as a comment, and `rexcee config check`
says what is wrong in it, with the line. The window reads it again as soon as it is saved. A line that is wrong is passed over, and
the rest counts.

Most of it is a list: `name = value`, `key f5 = split-right`, `host laptop = me@laptop.local`. This page is about the rest.

## Values and conditions

```
let work = "/Users/me/work"

if system is "mac" and computer is not "studio"
  font-size = 14
else if system is "windows"
  font = Cascadia Mono
else
  font-size = 12
end
```

`system` is `mac`, `linux` or `windows`; `computer` is what the computer calls itself, up to its first dot. `let` gives a name a value for all that comes
after it. A line under a condition that does not hold is not read. When you choose a theme or a setting in the window, lines
under conditions stay as they are; where one of them would win, the new line goes to the end of the file.

## Commands of your own

```
command tests "Run the Tests"
  let made = call block.split way: "down", command: ["make", "test"], keep: true
  let over = call block.wait block: made.block
  if over.exit is 0
    say "All is well"
  else
    say "Failed with " + over.exit
  end
end

key f6 = tests
```

It is in the window's list of commands, a key can do it, and so can `rexcee do tests`, for which no window need be open. The steps are:

| Step | What it does |
|---|---|
| `let name = value` | gives a name a value, or a new one |
| `call method name: value, …` | asks the server; PROTOCOL.md lists the methods. `let x = call …` keeps the answer |
| `try call …` | the same, but a refusal is null and does not end the command |
| `do split-right` | one of the window's commands, as `rexcee keys` lists them, or one of your own; also `do scroll -5`, `do send-key ctrl-c`, `do send-text "ls"` and `do use-theme Abyss`. It does not wait for its end |
| `wait 2s` | waits; also `500ms`, `10m`, `1h` |
| `say text` | shows a line in the window; `rexcee do` prints it |
| `if …`, `else if …`, `else`, `end` | |
| `for name in list` … `end`, `while …` … `end` | |
| `return value` | ends it; `rexcee do` prints the value |

A command can call what begins with `session.`, `window.` and `block.` but for `block.show`, `block.hide` and `block.size`; and `state.get`,
`state.undo`, `client.do`, `client.ask`, `client.open`, `client.list`, `folder.list`, `port.list` and `server.status`. A call that names no session, window or block
is for the one where the command began.

A command can ask its user something, in the window, and go on with the answer:

```
command branch "New Branch…"
  let made = call client.ask title: "New branch", value: "feature/"
  if made.answer
    call window.create command: ["git", "switch", "-c", made.answer], keep: true
  end
end
```

With `items: ["main", "next"]` there is a list to choose from, `several: true` takes any number of it, and `other: true` also a text that is not in it. `answer`
is null when the user pressed Escape, said nothing for 5 minutes, or closed the window.

`rexcee do ./steps`, with a `/` in it, runs a file that has the steps alone; `rexcee do -` those from its input, and `rexcee do -e 'step' 'step'`
its words. `rexcee do tests branch=main n=2` hands values on: `args.branch` is `"main"` and `args.n` is 2.

While another computer shows in the window, your command runs there, on its sessions. Its `do` then takes the window's commands alone.

## When something happens

```
on blocked
  call block.rename name: "waits: " + block.report.message
end

on block-ended
  if event.exit is not 0
    say block.label + " failed"
  end
end
```

| Event | When |
|---|---|
| `start`, `config` | the server started; it read the configuration again |
| `session-new`, `session-closed`, `window-new`, `window-closed`, `block-new`, `block-closed` | |
| `block-ended` | a block's program ended: `event.exit` |
| `folder` | a block's program went to another folder |
| `working`, `blocked`, `error`, `done`, `idle` | a program says it does this |
| `alert` | a program wants its user while they look elsewhere |
| `notice` | a program told something: `event.title`, `event.text` |
| `report` | anything in what a program says of itself: `event.state`, and if given `message`, `title`, `progress`, `app`, `kind` |
| `title` | a program gave its terminal another title: `event.title`, `event.was` |
| `program` | another program has the terminal: `event.program`, `event.was` |
| `ports` | programs of a block listen on others than before: `event.opened`, `event.closed` and all of them, `event.ports` |
| `size` | a block has another size: `event.columns`, `event.rows` |
| `session-renamed`, `window-renamed`, `block-renamed` | `event.label`, `event.was` |
| `window-active`, `block-active` | another window of a session, or block of a window, is the active one: `event.was` is the number of the one before |
| `client-new`, `client-closed` | a window came or went: `event.client`, its number, and `event.called`, its name |
| `client-shows` | a window shows another session: as above |
| `copied` | the user copied text from a block with the mouse or in copy mode: `event.text`, or null if it is longer than 64 KiB, and `event.length`, in bytes |
| `link` | the user clicked a link or a file's name in a block: `event.address`, whether it was opened or not |

In a block whose program is on another computer, the last two have its name as `event.host`.

This computer's server does it, whether a window is open or not, for its own sessions. What begins more than 30 times in 10 seconds feeds itself: it is left out until
the configuration is read again. Of `title`, `program`, `report`, `size` and `ports`, which programs may change as often as they like, only those above
that number are left out. Titles and sizes are looked at a few times a second, ports every 2 seconds, and only while something waits for them. `rexcee events --named` prints what happens, and with `--json` all that `event` has.

## Values

Texts are `"…"` with `\n`, `\r` (Return, for a terminal), `\t`, `\e`, `\"` and `\\`. There are numbers, `true`, `false`, `null` and lists, `[1, 2]`. `a.b` and
`a[0]` take something out; what is not there is null. `+ - * / %` count, and `+` puts texts and lists together. Compared is with `is`, `is not`, `<`, `>`,
`<=` and `>=`, and joined with `and`, `or` and `not`. A condition holds unless it is `false` or `null`.

| | |
|---|---|
| `length(x)`, `has(x, y)` | of a text or a list |
| `begins(x, y)`, `ends(x, y)`, `lower(x)`, `last(x)` | texts; `last` is what follows a path's last separator |
| `lines(x)`, `words(x)` | a text as a list |
| `text(x)`, `number(x)`, `round(x)` | `number` is null for what is none |
| `env(x)` | a variable, or null |

In commands and reactions `block` is as the state has it (`id`, `label`, `title`, `folder`, `running`, `exit`, `report`), `window` and `session` have `id` and
`label`, `event` has `name`, and `args` what was handed on. Each is null where there is none.

## What to mind

- What programs call themselves and tell comes from them, also over ssh from elsewhere. Do not write it into a shell with
  `block.write`: hand it to a program as one of its words, `command: ["my-program", event.text]`, where nothing reads it as a command.
- What is copied may be a password. Every program of yours can hear it with `rexcee events`, as it can read the clipboard.
- A command ends after a million steps. At most 64 run at a time.
