# Lists

## Built

- The **Inbox** is always there and can't be renamed or deleted; quick
  capture goes to the list showing.
- Lists are created, renamed (from the name field at the top of list
  settings) and deleted in Tick. A rename carries the default list and
  commands with it.
- The **default list** is the one Tick opens on. Turning it off hands it
  back to the Inbox.
- **Hide done items**, per list: done items don't show. Items ticked off
  while the list is showing stay, struck through, until you switch lists.
  "All done" shows when everything is hidden. Saved today in
  `.tick/settings.json`; moving to frontmatter (below).

## Planned

- Lists move to `Tick/Lists/`, the Inbox included. See
  [Vault layout](../architecture/vault-layout.md).
- Each list's settings live in its frontmatter: `tick-hide-done`, and
  `tick-filter`, a list of criteria. See
  [List files](../architecture/list-files.md).
- **A list's filter applies to that list alone.** Views gather items
  across lists with their own filters; a list's filter never affects a
  view, and a view's never affects a list.

## Open

- What a filter criterion looks like, and whether all must match or any.
- Items with more to them: notes, reminders, more metadata. See
  [open questions](../open-questions.md).
- Moving items between lists, and items with the same name.
