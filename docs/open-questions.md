# Open questions

## Filter criteria

- What a criterion looks like (tags, text, dates, done date…), written as
  strings in `tick-filter`.
- Whether every criterion must match, or any one.

## Items

- **Richer items.** Notes, reminders and other metadata. Options:
  inline fields on the line (like `added`), indented lines under the item,
  or a note file per item, linked from the line. Possibly a mix, by size.
  Whichever it is refers to the item by its list and ID.
- **Moving items** between lists.

## Lists and views

- Whether lists and views share one model, with each extending it.
- Quick capture while a view is showing.
- Whether a list and a view can share a name.

## Imports

- How lines that aren't checklist items come in, and whether a note
  becomes one list. See [Imports](features/imports.md).
- Samsung Notes: whether its text export keeps checklist ticks, or
  `.sdocx` has to be read.

## Command layers

- Holding to edit inside a layer: move the action to another dot, or
  nothing? (Phase 2 in [Commands](features/commands.md#phases).)
- Where actions are arranged: the commands sheet, or on the pad itself.

## Destinations

On hold. See [Destinations](architecture/destinations.md#open-questions):

- Whether a sheet a command opens comes up on its own, or with settings
  underneath.
- Which destinations a command can save.

## System buttons

- What the lists button's hold action should be. For now it opens the
  picker, the same as a quick press.

## Elsewhere

- Where search goes now the pad's lists button has its place.
