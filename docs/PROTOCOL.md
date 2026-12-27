# The protocol

A unix socket, `~/Library/Application Support/RexCee/server.sock` (on Windows `%APPDATA%\RexCee\server.sock`), or what `REXCEE_SOCKET` names. The server holds a lock on
`<socket>.lock`, so there is one. All goes over it as frames:

| Bytes | What |
|---|---|
| 4 | the length of what follows, big-endian |
| 1 | the kind: 0 message, 1 output of a block, 2 input for a block |
| 8 | the block's number, big-endian; 0 for a message |
| rest | JSON for a message, else the terminal's bytes |

A request is `{"id", "method", "params"}`; its answer `{"id", "result"}` or `{"id", "error": "text"}`. Without being asked the
server sends `{"event": "state", "state"}` to those who watch, and `{"event": "size", "block", "columns", "rows"}` to those who
show the block. A size comes before the output that was written for it.

`way` is `left`, `right`, `up` or `down`. `ratio` is the first part's share, 0.5 if left out.

| Method | Parameters | Result |
|---|---|---|
| server.status | | version, process, socket, seconds, sessions, blocks, clients |
| server.stop | | |
| state.get | | the state |
| state.watch | | the state as an event, now and with each change |
| session.create | name, window (its name), and *start* | session, window, block |
| session.rename, session.close | session; name | |
| window.create | session, name, focus, and *start* | session, window, block |
| window.rename, window.focus, window.close, window.balance | window; name | |
| window.ratio | window, split, ratio | |
| block.split | block, way, ratio, focus, and *start* | session, window, block |
| block.focus | block; with way, its neighbour there | block |
| block.zoom | block, on (else it changes) | |
| block.swap | block, with | |
| block.move | block, beside, way, ratio | |
| block.widen | block, way, amount (0.05) | |
| block.rename, block.close | block; name | |
| block.write | block, text | |
| block.capture | block | text, with the rows that scrolled away |
| block.wait | block | its exit status, once it ended |
| block.show, block.hide | block | show sends what is on it, then its output |
| block.size | block, columns, rows | |

*start*: `command` (a list of texts; else the login shell), `folder`, `label`, `keep` (whether the block stays when the program
ended).

A block has one size, the one asked for last. The server's terminal answers a program's questions; a client drops its own
terminal's answers, or the program would get two.
