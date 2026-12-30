# The protocol

A unix socket, `~/Library/Application Support/RexCee/server.sock` (on Windows `%APPDATA%\RexCee\server.sock`), or what `REXCEE_SOCKET` names. The server holds a lock on
`<socket>.lock`, so there is one. All goes over it as frames:

| Bytes | What |
|---|---|
| 4 | the length of what follows, big-endian |
| 1 | the kind: 0 message, 1 output of a block, 2 input for a block |
| 8 | the block's number, big-endian; 0 for a message |
| rest | JSON for a message, else the terminal's bytes |

From another computer the same frames go through ssh: `rexcee pipe` there starts the server if need be, writes the line `RexCee pipe 1`,
and from then on hands on what comes and goes. What a login script writes before that line is passed over.

`rexcee pipe --paired NAME` ends at once when no device of that name is paired any more. `rexcee pipe --watch` first has the server limit the connection (`client.limit`), so that it answers `state.get`, `state.watch`,
`block.show`, `block.hide` and `block.capture` alone. `client.show` and `block.size` have no effect then, input is dropped, all else is
refused, and `state.watch` first gives `{"event": "limit"}`.

A request is `{"id", "method", "params"}`; its answer `{"id", "result"}` or `{"id", "error": "text"}`. Without being asked the
server sends `{"event": "state", "state"}` to those who watch, and `{"event": "size", "block", "columns", "rows"}` to those who
show the block. Those who watch also get `{"event": "notice", "block", "title", "text"}` for what a program tells its user (OSC 9
and OSC 777), and one that gave commands gets `{"event": "do", "name"}`. A window may be told `{"event": "open", "address"}`, and `{"event": "say", "text"}` to show. A size comes before the output that was written for it.
Those who show a block get `{"event": "clipboard", "block", "text"}` when its program puts a text on the clipboard (OSC 52), and the same without
`text` when it wants to read it: the answer is then typed into the block.

`way` is `left`, `right`, `up` or `down`. `ratio` is the first part's share, 0.5 if left out.

| Method | Parameters | Result |
|---|---|---|
| server.status | | version, process, socket, seconds, sessions, blocks, clients |
| server.methods | | a list: method, about, takes and gives (each a list of name, kind and needed; `gives` a word where the answer is no object), commands (whether a command of the configuration may call it), watchers (whether a limited connection may). `rexcee methods` shows it |
| server.stop | forget (nothing is kept, and what was is taken away) | |
| config.reload | | the server reads the configuration again, and those who watch get `{"event": "config"}` |
| state.undo | | block: the first of what was closed last with `undo` and is back |
| client.show | session (that the user has before them, or 0), commands (a list of names), name (of the client, taken the first time), aside (this session is not one to begin with, as the quick terminal's) | |
| client.list | all | the clients that gave commands, or all: client, session, commands, shows (blocks), idle (seconds since it was used), limited, asks (it is the one that asks), name |
| client.do | name, client | that client, else the one used last, is told to do it |
| client.do, with the name of one of the user's own commands | args, block | as script.run; no window is needed |
| client.visit | address or folder, client | the window chosen in the same way shows what a `rexcee://` address names, or opens a shell in that folder of this computer (it is told `{"event": "folder", "address"}`) |
| client.open | address, client | that window, else the one used last, is told to open an address or a file's whole path. For another computer it opens addresses alone, `http`, `https` and `mailto`, and asks its user first |
| client.ask | title, hint (what an empty field says), value (what is in it to begin with), items, several, other, for (milliseconds; 5 minutes if not given, an hour at most), block, client | once the user said something: `answer`, a text, or a list with several; `typed` when it is none of the items. Without an answer `why` is dismissed, late or closed. Items are texts, where tabs part what is answered, a title and what stands beside it, or objects with id, title, detail and marked. The window that asks is chosen as for client.do |
| client.answer | question, answer, typed | for windows that gave `asks` to client.show. They get `{"event": "ask", "question", …}`, answer with this, and get `{"event": "unask", "question"}` when nobody waits any longer |
| client.tell | what (`copied` or `link`), text, block | a window tells what its user did, for commands and connections that wait for it; it is not kept |
| client.limit | | from now on this connection may only watch, for as long as it lasts |
| script.run | text (the steps, docs/CONFIGURATION.md), name, line (of the first step, for mistakes), values, args, block | at its end: said (a list), result |
| event.watch | | from now on `{"event": "happened", "what"}` for each thing that happens |
| agent.lend | path: the socket of an ssh agent, for blocks that start while the connection holds. They get `SSH_AUTH_SOCK=<socket>.agent`, which leads there | |
| block.run | as for window.create, without session and name | block. It is in no window; `state.get` lists it among the blocks alone |
| block.aside | block | takes it out of its window, into the background |
| block.bring | block, session; without one a new session is made | session, window, block |
| client.rename | client, name: not a number alone | |
| folder.recent | | folders: the whole paths of those that blocks stayed in lately, the last first |
| folder.list | path, `~` for the home folder | path, windows (true there), folders, files: names without control characters |
| file.begin | name, size, block | path of an empty file, windows. It is in the block's folder if a shell waits there for a command, else in `<socket>.files`, whose oldest files go when there is no room (`sent-files-limit`). With `size`, one that is not whole goes when the connection does |
| file.add | data: base64 of what follows, up to `size` | |
| file.find | names, block | path of the first that is there, seen from the block's folder, or ""; folder (true for one), name |
| state.get | | the state; its `last` is the session that a window showed last |
| state.watch | | the state as an event, now and with each change |
| session.create | name, window (its name), and *start* | session, window, block |
| session.rename, session.close | session; name | |
| session.fold | session, on (the other way round if left out), others (the others in its place) | |
| session.wait, window.wait | session, or window; for (milliseconds) | nothing, once it is gone; `late` when `for` was over first |
| session.move | session, place (from 0, among the sessions) | |
| window.create | session, name, focus, and *start* | session, window, block |
| window.rename, window.focus, window.close, window.balance | window; name | |
| window.mute | window, on (the other way round if left out) | |
| window.move | window, session (else its own), place (from 0; else after all others) | |
| window.out | window | session: the new one, or its own if it has that to itself |
| window.float | window, focus, x, y, w, h, and *start* | session, window, block |
| window.ratio | window, split, ratio | |
| block.split | block, way, ratio, focus, and *start* | session, window, block |
| block.focus | block; with way, its neighbour there, or the `next` or the one `before` | block |
| block.float | block, on (else it changes) | |
| block.away | block, on (else it changes): a floating block is put away, or shown | |
| block.programs | block | programs: each process, parent, name and ports (port, address, here: only this computer reaches it) |
| port.list | | ports of all blocks: port, address, here, process, name, block |
| block.lower | block: a floating one goes under the others | |
| window.away | window, on (else it changes): all its floating blocks | |
| block.place | block, x, y, w, h | |
| block.notify | block, title, text | |
| block.resume | block, command (a list of words; an empty one takes it away, and what programs reported too; without it nothing changes), stays (it outlives the program), process (one that the block's program has started, which tells it: refused if it is another's, or if the user has given a command that stays) | command, stays; folder for one that a program reported |
| block.again | block, process (that will be the program) | command, folder, named (the program gave the folder itself). Once only; an error when none waits |
| block.report | block, state (idle, working, blocked, error, done or clear), message, title, app, kind, id, progress | |
| block.mark | block, unread (true if left out) | |
| block.zoom | block, on (else it changes) | |
| block.swap | block, with | |
| block.move | block, beside, way, ratio | |
| block.apart | block | window: the new one, which it has to itself |
| block.clear | block, whole | all that it wrote goes but the row of the caret; with `whole` its terminal begins anew |
| block.widen | block, way, amount (0.05) | |
| block.rename, block.close | block; name | |
| block.write | block, text | |
| block.acts | block, acts: words, token, place | a program tells what it does by name. It is told to with a paste `TOKEN ACT TEXT`, the text in base64. No acts: it does nothing by name any more |
| block.act | block, act, text | has the program do it; without `act`: acts, place |
| block.carried | block | host, work: the computer that its program is on, and the `work` of its block there |
| block.capture | block, format | text, with the rows that scrolled away, a line for each that a program wrote; with the format `ansi` with its colours, but for a program that fills the screen |
| block.status | block | columns, rows, kept (rows, with the past), seconds, fills (whether its program fills the screen), shown (by how many clients) |
| block.wait | block; text, or state, quiet (milliseconds); for (milliseconds) | its exit status, once it ended; with text or quiet nothing, once it shows the text or wrote nothing for so long; `late` when `for` was over first |
| block.show, block.hide | block | show sends what is on it, then its output |
| block.size | block, columns, rows | |

`x`, `y`, `w` and `h` are parts of the window, from 0 to 1. `session.close`, `window.close` and `block.close` take `undo`: the
programs then run on for as long as `undo-time` says, usually 15 seconds, in which `state.undo` brings all back. With `others`, `window.close` closes the session's other windows
and `block.close` the window's other blocks. Those who show a block that was cleared get `{"event": "clear", "block"}`. In the state a block has `unread`, when it wrote
something that no user had before them, and `alert`, when it rang the bell or told something then.

*start*: `open` (a file or folder, in place of `command`: what opens it, the configuration of the computer that has it says), `host` (a computer of the server's configuration, or its address: the program runs there, as `block.run` of the server there with a token
as its `work`, and the block here runs `rexcee carry HOST TOKEN`; `folder` is one there), `command` (a list of texts; else the login shell), `folder`, `label`, `keep` (whether the block stays when the program
ended), `env` (a list of `NAME=value`), `shell` (that starts it; `none` for the program alone), `interactive` (that shell reads its
user's setup first; refused on Windows).

The server writes what it did into `<socket>.log`: when it started and stopped, clients and blocks by their numbers, and why a program did
not start. What is typed, written or run is not in it. A log of more than 1 MiB begins anew at the next start.

A block has one size, the one asked for last. The server's terminal answers a program's questions; a client drops its own
terminal's answers, or the program would get two.

## What is kept

With `keep-sessions` other than `nothing`, the server has the folder `<socket>.kept`, which the user alone may enter: `sessions.json` with
the state and the terminals' sizes, written within 2 seconds of a change, and with `all` a file `b<number>` for each block, what it shows
as text with colours, up to 2 MiB, written every 30 seconds at most and when the server ends. A server that starts takes the sessions over with
their numbers, and starts a shell in each block's folder. What programs were started with, their words and variables, is not kept.

The exception is a command that was given with `block.resume`. It is in `sessions.json` beside the terminal's size, and in no state that
clients get. It belongs to the program that has the terminal when it is given, and is forgotten once another has it.

## How programs start again

A block's first process has `OSC7577_TOKEN`, 43 random characters that are new for each block and each start. Programs report by the
[Program Resume Protocol](https://superlogical.com/rex/docs/build/program-resume), OSC 7577, with a hash over that token. The server takes a
report whose hash and time are right, from a process that runs below the block's own and belongs to the same user; one that is right but has
something wrong in it takes the process's command away. There is no token when `resume-programs` and all `again` rules say `never`, for a server that `root` runs, and
here for blocks of other computers, whose own server gives one. One that the server was itself started with is not passed on.

A command is kept in `sessions.json` as `again` beside the terminal's size, until 2 seconds after its process ended. Of several the server
takes the one whose process started the others. After a restart it types `rexcee again` into the new shell, with Enter only for
`resume-programs = always` or a rule that says so, and shows the command above it, with characters that cannot be seen written as `<U+202e>`. `rexcee again` asks for
the command by `block.again`, goes to the folder and becomes the program; on Windows it starts it and waits. If the program had named a
folder that is gone, it is not offered. A command that failed to start is not tried again.

With `again` rules in the configuration the server also reads the words of the program that has a terminal, in its first two seconds there,
and keeps those of one that a rule names in the same way. The rules are asked again when the command is offered.

## What programs say they are doing

A block's `report` in the state has what its program says: `state`, and if given `kind`, `progress`, `app`, `title` and `message`. It comes
from OSC 7501, the [Program Status Protocol](https://superlogical.com/rex/docs/build/program-status), revision 0.4, from `OSC 9 ; 4` until a
report of the first kind came, or from `block.report`. Of several records of a block the state has the foremost: blocked before error, working,
done and idle. It changes four times a second at most. What is done or failed goes when the user types there or marks it as read.

A block that carries ports has `work`: "forward", which `session.create`, `window.create` and `block.split` take. It does not come back after a restart.
