# What Rex does

The behaviour RexCee follows, in our words. The source is what Rex 1.0.2 says of itself: the help of its command line, the list
of its API's methods, its bundle's Info.plist and its list of actions. Nothing was decompiled. Texts, icons, themes, names and
file formats are not taken over, and RexCee does not speak Rex's protocol.

## Parts

- A server, started when it is needed, keeps every program. The window is only one of its clients: closing it ends nothing.
- A command line that can do what the window can, also from inside a terminal, where it knows its own block.
- The window, which is native.

## Things

- **Host**: a machine with a server; this one, or another over ssh.
- **Session**: named, with windows. Several clients may have the same session open.
- **Window**: a tab, with a layout.
- **Block**: a pane. Terminal is the usual type; others hold files being copied or a forwarded port.
- **Layout**: a tree of splits with ratios. Blocks may also float above it. One block can be zoomed to fill the window.

## Command line

| Group | What it does |
|---|---|
| make | new session; run a command in a window; split |
| look | list; capture a block's text; events as they come; wait for text, an exit or quiet |
| steer | send text and keys; focus, zoom, move, swap, resize; rename; close; several steps in one call |
| other | copy files to and from a host; forward ports; open files and addresses |
| server | run, start, stop, status, logs, install as a login service |
| set up | check and reload the configuration, list keys, shell completion, terminfo, a guide for agents |

Every command can answer in JSON.

## Window

- A sidebar of sessions and their windows, tabs, and blocks with edges to drag.
- A palette for every action, and keys that can be changed, with modes that show hints.
- Find in a block; a copy mode steered by keys; jumps from prompt to prompt.
- Unread and activity marks, notifications from programs, muting.
- A quick terminal that slides in with a global key.
- Undo for a closed block, window or session.
- Light and dark themes to choose from by name, fonts, cursor looks; a configuration written as a program, reloaded without a restart.
- macOS: AppleScript, Shortcuts, Finder services, an address scheme, a menu in the Dock, updates.
- Pairing with a phone by a code, and access through a private network.
