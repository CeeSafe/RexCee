# Privacy

This is the privacy policy of RexCee, for the app from the Microsoft Store, the downloads on GitHub and what is built from this
repository. It was last changed on 29 December 2026.

**RexCee sends nothing to its makers.** It has no account, no advertising, no statistics and no reports of errors, and it does not look
for updates by itself unless you have it do so.

## What it handles

- **What your terminals show and what you type.** RexCee's server keeps it in memory on your computer, so that a terminal is still there
  when the window opens again. So that sessions come back after a restart, the server also writes the sessions, with what their terminals
  showed, to a folder on your computer that only your account may enter. `keep-sessions = layout` leaves out what they showed, and
  `keep-sessions = nothing` keeps nothing and removes what was kept. Anything that is shown there, passwords included, can be seen by
  whoever can use your account on that computer.
- **Commands that bring programs back**, if a program reported one or you gave one with `rexcee resume`. After `rexcee agents install` that
  is also the number of the session of Claude Code or Codex. They are kept in that folder too, unless
  `keep-sessions = nothing`.
- **Names of sessions, programs and folders**, to show them in the window. They are kept in the same way.
- **The last 30 folders that your terminals stayed in**, to open a window there again. They are kept in the same way, and forgotten with
  `recent-folders = off`.
- **Your configuration**, if you make one: a text file in your own folder, with the addresses of other computers if you add any.
- **Your computer's name**, which a window tells the RexCee servers that it is connected to, your own and those of the computers that you
  added. `rexcee clients` lists it there. It is not written to a file.
- **Keys of devices**, if you use `rexcee pair`: the public key goes into the file that your computer's ssh reads. You see it before.

Programs that you run in a terminal do what they do anywhere else. This policy is not about them.

## What leaves your computer

Only what you ask for. When you have RexCee look for a new version, or a setting that is off at first does it once a day, it asks GitHub's
page of RexCee's releases; on a Mac it can fetch the new version from there. GitHub sees your address on the internet, as with any page;
RexCee sends nothing else. The Store's RexCee does not ask. When you connect to another of your computers, RexCee has the system's `ssh` do it: what the terminals there show
and what you type goes between the two, encrypted by ssh. When a paired device connects to your computer, it gets what the terminals
show. No server of ours is between them, and nobody else gets it from RexCee.

## Removing it

`rexcee server stop --forget` ends the server and removes what it kept, in memory and on the disk; without `--forget` the sessions stay
on the disk, to come back. Your configuration stays when RexCee is removed. For the app from the Store it is in the
folder `.rexcee` in your user folder, otherwise where `rexcee config path` says. `rexcee pair list` and `rexcee pair remove NAME` are for
the devices. Do that before you remove RexCee.

## Questions

Ask at https://github.com/CeeSafe/RexCee/issues. That page is public, so leave out what is private. If RexCee comes to handle more, this
page is changed first, and its history is in the repository.
