# Lists

## Built

- Every list is a file in `Tick/Lists/`, the Inbox included. A list can't
  be called "Inbox".
- The **Inbox** is always there and can't be renamed or deleted; quick
  capture goes to the list showing.
- Lists are created, renamed (from the name field at the top of list
  settings) and deleted in Tick. A rename carries the default list and
  commands with it.
- The **default list** is the one Tick opens on. Turning it off hands it
  back to the Inbox.
- **Hide done items**, per list: done items don't show. Items ticked off
  while the list is showing stay, struck through, until you switch lists.
  "All done" shows when everything is hidden. Saved in the list's
  frontmatter as `tick-hide-done: true`, so it goes with the file and can
  be changed in Obsidian.
- **Icon**, per list: an emoji or one of the built-in icons, the same
  choice commands have. Set from an Icon row in list settings, with "Use
  the default icon" to go back. Shown beside the list's name at the top of
  the home screen, in the list picker and in search. Saved in the list's
  frontmatter as `tick-icon`.
- **Item IDs**: every item ends with an ID (`^t3k9a2`) that Tick finds it
  by. Items typed in Obsidian get one the next time Tick reads the list.

## Planned

- `tick-filter` in a list's frontmatter: a list of criteria. See
  [List files](../architecture/list-files.md).
- **A list's filter applies to that list alone.** Views gather items
  across lists with their own filters; a list's filter never affects a
  view, and a view's never affects a list.

## Open

- What a filter criterion looks like, and whether all must match or any.
- Items with more to them: notes, reminders, more metadata. See
  [open questions](../open-questions.md).
- Moving items between lists. (Items can already share text: each has
  its own ID.)
