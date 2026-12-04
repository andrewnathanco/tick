# Views (Planned)

A view gathers items from several lists and filters them: for example,
everything open across Groceries and Inbox.

- Saved as a file in `Tick/Views/`, with its settings in frontmatter and an
  empty body. See [List files](../architecture/list-files.md).
- **Settings**: which lists to draw from, hide done, filter, and whether
  it's the default list. The same settings tab as a list.
- **Shown grouped** under each source list's name, in list order.
- **Its own filters only.** The source lists' filters and hide done don't
  apply in a view.
- Ticking or editing an item in a view changes it in its own list's file.
- A view can be the **default list**, can be **opened by a command**, and
  appears in the **list picker**.
- Deleting a view deletes only the view's file, never items.
- **Outside changes**: a view watches every source list's file. A slower
  check than a single list's is fine.

## Open

- Quick capture while a view is showing: disabled, or into one of its
  lists.
- Whether a list and a view may share a name.
- How items are identified across files; see
  [open questions](../open-questions.md).
