# Pairing: threat model and design

Phase 12 of docs/PLAN.md. Way A below is built, with looking on alone; B and C are not. It asks how a device could reach RexCee without the user setting up ssh, what could
go wrong, and whether that is worth it.

## The advice in short

**Do not build a listener of our own now.** Whoever may speak to RexCee's server has a shell, and the CeeSafe libraries that would guard
the door say themselves that they are not to protect anything yet. ssh does the job for every device that RexCee runs on.

What was done instead:

1. `rexcee pair` makes adding a device to ssh easy, with a key that can do nothing but RexCee.
2. With `--watch` the device may only look on, which is the one thing that ssh alone cannot give.

A listener of our own is to be looked at again when the conditions at the end are met.

## What there is to protect

| What | Why it matters |
|---|---|
| The right to write to a block | It is a shell of the user's: their files, their keys, the computers they are logged in to |
| What blocks show, and what scrolled away | Passwords and tokens that were printed, source code, customers' data |
| The right to start programs | `session.create` and its like take any command |
| That sessions go on | `server.stop` ends all of them |
| What the user believes they see | Someone who types in the wrong computer's shell does the harm themselves |

A client may do all of it, unless its connection was limited to looking on. So but for those, "may connect" and "may run anything as the
user" are the same.

## Who is trusted today

- **This computer:** whoever can open the socket. Its folder is the user's alone (0700; on Windows inside the user's own profile). The
  user's other programs can open it, and could do as much without RexCee. An administrator can too.
- **Another computer:** whoever ssh lets in. RexCee opens no port, keeps no key and asks for no password.

## Who might attack

| Who | What they can do | Today | With a listener of our own |
|---|---|---|---|
| Someone in the same Wi-Fi | Read, change and make up traffic; try to connect | ssh's to stop | Ours to stop, before anything else is read from them |
| Anyone on the internet | Try to connect, if a router passes the port on | ssh's to stop | Ours; and flooding, and guessing codes |
| A web page the user visits | Have the browser connect to this computer and to the local network | Browsers do not open Unix sockets | A real danger: other programs' local ports have been attacked so |
| A paired device that is stolen | All that the device may | Remove its key from `authorized_keys` | Ours: a list of devices, and ending what is connected |
| A computer that the user connects *to*, and that is hostile | Answer with anything | It can show what it likes in its own blocks and notices, no more; see below | The same |
| Another user of this computer | Open the socket, if its place lets them | Closed at the usual place | The same |
| Someone who looks over a shoulder | Read a pairing code | There is none | The code must be of use once, and for a short time |
| Someone who changes our libraries or builds | Everything | The same | The same |

Not defended against, now or then: an administrator or malware on either computer, someone at an unlocked keyboard, and flooding by
someone in the same network.

## What writing this found

Both were in hosts over ssh (phase 9), and are closed:

1. **A host could operate the window that looks at it.** `client.do` is for scripts, and the window obeyed it from any server. A host that
   sent `host-next` had the window go over to this computer, so what the user typed next went to a shell here. Now a window tells a host
   none of its commands, and passes over a `do` that comes from one. So `rexcee do` typed on a host does not reach a window elsewhere.
2. **A notice from a host did not say where it is from**, and could pass for this computer's. Now the host's name is before the title.

Looked at and in order: programs cannot reach the clipboard (OSC 52 is not acted on), `config` events from a host are passed over,
`rexcee://` addresses only show things, and a frame longer than 64 MiB ends the connection. A socket at a place of one's own
(`REXCEE_SOCKET`) gets the rights that the umask leaves; with the usual 022 others cannot write to it, and so not connect. It would be
better to set 0600 ourselves, which is not done yet.

Not looked at: how the terminal takes damaged or hostile output. It is memory-safe, but it was not fuzzed here.

## What there is to build on

| What | What it says of itself, or what we know | For a listener |
|---|---|---|
| ceetls | "No outside review … do not use it to protect anything". TLS 1.3 with client certificates, checked against others' tests | The best fit, once reviewed |
| ceessh | "No outside review. Do not use it to protect anything yet". A server only | Would double what the system's sshd does |
| ceeauth | "Not ready to protect anything" | For accounts on the web, not for this |
| CeeSafeLibs `tls` | OpenSSL 3, which is reviewed and kept up | Sound, but it is C: against this project's rule |
| lib/std | ChaCha20-Poly1305, AES-GCM, SHA-256, HMAC, random numbers | Parts only. A protocol of our own from them is what not to do |
| A key exchange from a short code (PAKE, such as SPAKE2) | We found none in these | Without one a code of six digits is not safe: who sits in between can try all of them |
| The system's OpenSSH | Reviewed and attacked for decades; on all three systems | Used today |

## The ways it could be done

### A. ssh, made easy (built)

`rexcee pair add NAME KEY` on the computer to be reached takes the public key of the other device, shows its fingerprint, and once the user agrees
adds one line to `~/.ssh/authorized_keys`:

    restrict,command="/path/to/rexcee pipe --paired laptop" ssh-ed25519 AAAA… rexcee:laptop

- `restrict` takes away forwarding of ports, agents and X11, and a terminal of ssh's own. `command` lets the key do nothing but RexCee.
- That is order, not a wall: who may type into a block has a shell. A wall is `--watch`: the line then runs `rexcee pipe --watch`, which has
  the server limit the connection before the device can say anything. The server holds to it, not the pipe or the window: it answers
  five methods, listed in docs/PROTOCOL.md, drops input and refuses all else, what is new included. A server of an older version does not
  know the limit, and then there is no connection. What such a device sees is still all that the blocks show, with what scrolled away.
- One that looks on can have a program that fills the screen draw itself anew, as any that shows a block does. It changes nothing else.
- `rexcee pair list` and `rexcee pair remove NAME` touch only lines that are ours: they begin with the `command` above and end in
  `rexcee:NAME`. The file is written anew beside the old one and put in its place, so that a failure does not lock the user out. One that
  is a link is left alone.
- A key that is in the file already is refused: ssh takes the first line that fits, which could be one that opens everything.
- Removing a device does not end the connection that it has. A login of ssh can carry further ones for which ssh reads no keys, so the line
  runs `rexcee pipe --paired NAME`, which looks each time whether the device is still in the file. Lines from before this, and those that
  an administrator of Windows puts in by hand, lack it: for such a device remove it, and end its connection.
- `cp` and `forward` need a usual key; with this one they are refused.
- The computer must run sshd. RexCee says so, and never turns it on itself.
- On Windows the keys of administrators are in a file for the whole computer (`administrators_authorized_keys`). `rexcee pair` leaves
  that alone, and shows the line to put there.

New trust: none. New code that guards something: the writing of one line, and the list of what a watcher may do.

### B. A listener of our own

For a device without ssh. In case it is ever built:

- **Off until the user turns it on**, for one network address that they choose, never all of them.
- **TLS 1.3 with a key for each side**, made at pairing and kept by both. No certificates of authorities, no names, no older versions, no
  resumption with early data.
- **Pairing by a picture, not by a short code.** The computer shows a QR code with its address, its key's fingerprint and a secret of
  128 random bits, good for two minutes and one use. The device checks the fingerprint, then shows the secret inside the connection. The
  computer names the device and asks the user, on its own screen, to agree.
- **Nothing before that.** Until a device is known, one small message is read, of a fixed greatest size and within a few seconds. Frames,
  JSON and the terminal come after.
- **Against web pages:** the first bytes must be TLS with our own ALPN name and a client's key, which a page cannot send. Never HTTP or
  WebSocket.
- **Rights by device**, watching unless the user says otherwise. A device never gets `server.stop`, `client.do`, or the pairing of others.
- **A list** with each device's name, when it was paired and last seen. Removing one ends its connection at once.
- **A sign in the window** as long as another device is connected.

New trust: ceetls, the pairing, the list of devices, and that all of it stays right with every change.

### C. A server in between, on the internet

For devices that cannot reach each other. It brings all of B, and a service that someone has to run, pay for and answer for. A private
network (WireGuard, Tailscale and such) solves the same with A, without our doing anything. Not advised.

## A phone

It is the case that pairing is usually for, and RexCee has no app for one. Until then a phone reaches a session with any ssh app:
`rexcee ls` and `rexcee capture` work there, though nothing draws the blocks. An app on CeeUI could speak A if it brought an ssh client,
and CeeSafe has none (CEESAFE_FINDINGS.md, 25). So the order is: decide on the app first, then on B.

## When to look at B again

All of these:

1. ceetls had a review from outside, its findings are fixed, and it no longer says not to use it; or the project takes OpenSSL.
2. There is a device that A cannot serve and that someone wants to use, which means a phone app.
3. Looking on alone, which is there now, has been in use for a while.
4. The terminal and the frames were fuzzed with hostile input.
5. Someone other than its author has reviewed the pairing itself.

## How it is checked

| Step | Checks |
|---|---|
| What was closed | `app/tests/hosts_test.cee`: a host that sends `do` changes nothing in the window, and its notices carry its name |
| `rexcee pair` | `cli/tests/pair_test.cee`: adding, adding twice, removing, lines of others left to the letter, a file without a last line end, a key that is none, a name with a quote or a line end in it |
| The key | `cli/tests/pair.sh`, against a real sshd: another command and a forwarded port are refused |
| Looking on | `cli/tests/pair.sh` tries every method of docs/PROTOCOL.md as a watcher, and all but the five are refused. Typing into the window was tried by hand |

## Questions for the user

1. Is A enough, or is a phone app wanted? Everything about B hangs on that.
2. Does the rule "no C" also hold for security, should B come before ceetls is reviewed? The advice is to wait rather than to break it.
