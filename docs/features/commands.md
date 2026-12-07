# Commands

A command is a name, a chain of dots, a symbol and an action, saved in
`.tick/commands.json`.

A symbol is an emoji or one of the built-in icons; lists use the same
choice for their icon. A new command whose action opens or adds to a list
starts with that list's icon, until a symbol is picked for it. Editing a
command never changes its symbol this way.

## Actions

| Action | Status |
| --- | --- |
| Open a list | Built |
| Add to a list (quick capture into it, staying on the list showing) | Built |
| Create a list | Built |
| Open a view | Planned, with [views](views.md) |
| Log a timestamped entry | Planned |
| Tick off an item | Planned |
| Run an iOS Shortcut or open a URL | Planned |

"Add to a list" can't target a view: a view has no file of its own to add
to. The action sheet's list picker shows views only for actions that can
use them.

Deleting a list in Tick deletes the commands that use it, after saying how
many. A list deleted outside Tick leaves its commands saying it's missing.
