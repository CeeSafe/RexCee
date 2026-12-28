# Privacy

This is the privacy policy of RexCee, for the app from the Microsoft Store, the downloads on GitHub and what is built from this
repository. It was last changed on 28 December 2026.

**RexCee sends nothing to its makers.** It has no account, no advertising, no statistics and no reports of errors, and it does not look
for updates by itself.

## What it handles

- **What your terminals show and what you type.** RexCee's server keeps it in memory on your computer, so that a terminal is still there
  when the window opens again. It is not written to disk by RexCee, and it is gone when the terminal or the server ends. Anything that is
  shown there, passwords included, can be seen by whoever can use your account on that computer.
- **Names of sessions, programs and folders**, to show them in the window. They are in memory too.
- **Your configuration**, if you make one: a text file in your own folder, with the addresses of other computers if you add any.
- **Keys of devices**, if you use `rexcee pair`: the public key goes into the file that your computer's ssh reads. You see it before.

Programs that you run in a terminal do what they do anywhere else. This policy is not about them.

## What leaves your computer

Only what you ask for. When you connect to another of your computers, RexCee has the system's `ssh` do it: what the terminals there show
and what you type goes between the two, encrypted by ssh. When a paired device connects to your computer, it gets what the terminals
show. No server of ours is between them, and nobody else gets it from RexCee.

## Removing it

Ending the server removes what is in memory. Your configuration stays when RexCee is removed. For the app from the Store it is in the
folder `.rexcee` in your user folder, otherwise where `rexcee config path` says. `rexcee pair list` and `rexcee pair remove NAME` are for
the devices. Do that before you remove RexCee.

## Questions

Ask at https://github.com/CeeSafe/RexCee/issues. That page is public, so leave out what is private. If RexCee comes to handle more, this
page is changed first, and its history is in the repository.
