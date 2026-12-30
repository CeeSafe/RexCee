# For administrators

An administrator can fix settings for everybody who uses a computer, and turn off what connects RexCee with other computers. The
users see in the settings what is fixed and by whom, and cannot change it.

## Where

| System | Place |
|---|---|
| macOS | the file `/Library/Application Support/RexCee/fixed` |
| Linux | the file `/etc/rexcee/fixed` |
| Windows | the value `Fixed` in `HKLM\SOFTWARE\Policies\RexCee`, of the type `REG_SZ` or, with a string for each line, `REG_MULTI_SZ`, which must have no empty line |

No setting and no variable has RexCee look elsewhere. The file and its folder must be root's, and neither a group nor others may write
them. For macOS and Linux, with the folder for the system:

    sudo install -d -m 0755 -o root /etc/rexcee
    sudo install -m 0644 -o root fixed /etc/rexcee/fixed

## What

Lines like those of the user's file, without conditions and values. `#` begins a comment.

    managed-by = Example Corp
    remote = off
    clipboard-read = never
    install-updates = off

| Name | |
|---|---|
| `managed-by` | who fixed it, as the users are told |
| `remote = off` | no other computer is reached, none reaches this one through `rexcee pipe`, and no device is paired |
| `pairing = off` | no device is paired, and those that were get no connection |
| any setting of `rexcee config init` that is `name = value` | its value for everybody. Not themes, colours, keys, hosts, and the quick terminal's key. With `resume-programs` the users' own `again` rules can allow less, and never more |

`on` for `remote` or `pairing` is the same as no line.

A name that this RexCee does not know is told and passed over, so that one file can serve several versions. **A value that is wrong, or a
file that others could have written, turns off `remote` and `pairing`:** it cannot be known what was meant.

## Afterwards

`rexcee config fixed` tells what holds, also with `--json`, and ends with 1 when something is wrong. A server and windows that run take
new rules after `rexcee config reload` or when they start anew. Connections that are open stay until they end.

## What it is not

It governs RexCee, and not the user. Who has a shell can still start `ssh`, or a program that they built themselves. To keep people off
other computers, use the network and the settings of ssh's server. A RexCee before this version knows no rules at all.
