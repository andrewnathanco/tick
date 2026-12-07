# Open questions

## Filter criteria

- What a criterion looks like (tags, text, dates, done date…), written as
  strings in `tick-filter`.
- Whether every criterion must match, or any one.

## Items

- **Stable identity.** Items found by position break down once items can
  share a name or move between lists, and views touch many files. Obsidian
  block IDs (`^t3k9a`) would give each item an ID, at the cost of a code on
  each line (hidden in Obsidian's reading and live preview modes).
- **Richer items.** Notes, reminders and other metadata. Options:
  inline fields on the line (like `added`), indented lines under the item,
  or a note file per item, linked from the line. Possibly a mix, by size.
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

## Elsewhere

- Where search goes now the pad's lists button has its place.
