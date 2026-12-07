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
| Pick a list (a target: its actions show in the next layer) | Built |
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

## Targets and their actions

A command whose action is **Pick a list** picks a target rather than doing
something. Locking in a layer after it (see
[Command pad](command-pad.md#layers-built)) shows the **target actions**
for that kind of target:

| Target | Actions | Default (let go without picking) |
| --- | --- | --- |
| List | Open, Add | Open |

- **The same dots for every target of a kind (Built, with defaults).**
  Open is on dot 4 and Add on dot 7, for every list, so "pick a list, then
  add" ends with the same movement whichever list it is. Moving them isn't
  built yet. `ActionLayout` already holds actions moved from their default
  dot, ready for when they can be.
- In code:
  - `PadTarget` (`ListTarget`) and `TargetKind`;
  - `TargetAction`, which turns into a command action on a target
    (`TargetAction.add.on(ListTarget(path))` is "add to that list");
  - `ActionLayout`.

  All in `lib/models/pad_target.dart`. A new kind of target, or a new
  action, is added there, and the pad doesn't change.
- Saved in `.tick/commands.json` as `{"type": "selectList", "list": …}`.

### Phases

The plan for layered commands, in order. Update this as phases are built
or the plan changes.

1. **Layers (Built, 2026-12-07).**
   - The pad's layers engine and the medium hold, marked on the edit ring.
   - "Pick a list", with Open and Add on fixed dots, and Open when letting
     go without picking.
   - Open and Add commands made before this stay as they are: Tick is in
     beta with no users yet, so there's no vault update to merge them.
2. **Moving actions.**
   - Arrange where each action sits, once for every target of a kind (A).
   - Saved per vault in `commands.json`, under an `actions` key by target
     kind, into `ActionLayout.moved`.
   - To decide: what holding to edit does inside a layer (move the action
     there, or nothing), and where actions are arranged (the commands
     sheet, or on the pad itself).
3. **More target kinds.**
   - Views, once [views](views.md) are built, sharing the list actions
     where they make sense ("Add" can't target a view).
   - Each new kind adds its actions to `TargetAction`; the pad doesn't
     change.
4. **Deeper layers**, such as list, then item, then an action on the item.
   - The pad and `ChainCubit` already allow any depth.
   - `CommandsCubit.layerAfter` needs to give layers after a pick, and
     target actions need to be able to pick a target of their own.
   - Depends on [item IDs](../architecture/list-files.md#item-ids-built),
     which are built.
5. **A target's own extras (C).**
   - Actions for one target on the dots its kind's actions leave free,
     such as "add milk" on Groceries.
   - Saved with that target's command. The layer shows the kind's actions
     merged with the target's extras.
