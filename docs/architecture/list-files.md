# List files

## Lists (Built)

A list is a markdown file in `Tick/Lists/`, the Inbox included
(`Tick/Lists/Inbox.md`). Each task line is an item:

```markdown
- [ ] Buy milk [added:: 2026-12-03T14:32] ^t3k9a2
- [x] Call Sam [added:: 2026-12-02T09:00] [updated:: 2026-12-03T10:15] ^8fq0zc
```

- `added` and `updated` are Dataview-style inline fields Tick writes; the
  `^…` at the end is the item's ID (see below). The item's text is the
  line without them.
- Every other line (frontmatter, headings, notes, code blocks, blank lines)
  is kept exactly as written, and unchanged task lines keep their spacing
  and bullet style.

## List settings in frontmatter (Built)

A list's own settings go in its frontmatter, under `tick-` keys, so they
move with the file (renamed in Tick or in Obsidian) and sit next to the
user's own properties:

```markdown
---
tags: [home]
tick-icon: "🛒"
tick-hide-done: true
tick-filter: []
---
- [ ] Buy milk
```

- `tick-icon` (Built): the list's emoji or icon. An emoji is written
  quoted (`"🛒"`). An icon is written by its name (`cart`), one of the
  names commands use (`symbolIcons` in `models/app_symbol.dart`). Reading
  works the other way round: a known icon name is an icon, and any other
  text is an emoji, keeping only its first character. Taken out when set
  back to the default. Without it, the Inbox shows an inbox and other
  lists show a list.
- `tick-hide-done` (Built): a checkbox in Obsidian's properties. Written
  only when on; turning it off takes the line out.
- `tick-filter` (Planned): a list of criteria, as strings. Their syntax is
  [still open](../open-questions.md).
- Properties are read with the `yaml` package (`TaskList.properties`);
  broken YAML reads as no properties. Writing (`TaskList.setProperty`)
  works line by line: a property is replaced along with any lines that
  continue it, a new one goes at the end of the frontmatter, every other
  line stays exactly as written, a file without frontmatter gets some, and
  frontmatter left empty is removed.
- In code, a list's settings are `ListOptions`, read from its frontmatter.
  The list settings sheet reads and writes them through a `ListCubit` of
  its own; the home screen reloads its list when settings close.

## Views (Planned)

A view is a file in `Tick/Views/` with frontmatter only; its body stays
empty.

```markdown
---
tick-lists: ["Tick/Lists/Groceries.md", "Tick/Lists/Inbox.md"]
tick-hide-done: true
tick-filter: []
---
```

`tick-lists` names the lists it draws from. The key name isn't settled.

## Item IDs (Built)

Every item has an ID, written as an Obsidian block ID at the end of its
line (`^t3k9a2`), and Tick finds items only by it: there's no fallback to
position or text.

- **Format**: 6 random lowercase letters and digits, like the IDs
  Obsidian makes. Anything Obsidian accepts as a block ID is read
  (letters, digits, `-`). Obsidian hides it in reading view and live
  preview; source mode and other apps show it.
- **Unique within its list.** Something pointing at an item from outside
  the list uses the list and the ID, as Obsidian's own links do:
  `[[Groceries#^t3k9a2]]`.
- **Every item gets one.** Items added in Tick get one as they're added.
  When Tick reads a list with items that have no ID (typed in Obsidian,
  say), or share one (a line copied), it gives them IDs and saves the file
  straight away. Only those lines change: the ID is added to the end. Every
  save checks the same, so a line put back by Undo whose ID has since been
  used gets a new one.
- **Kept through changes**: editing the text or ticking an item keeps its
  ID at the end of the line.
- Version 4 of the [vault layout](vault-layout.md) gives every item in an
  existing vault an ID.
- In code: `TaskItem.id`, `TaskList.indexOf(id)`, `needsIds` and
  `withIds(newId)`. `ListsRepository` takes IDs for `setDone`, `editItem`
  and `removeItem`, and throws `ListItemChanged` when no item has the ID.
  `ListCubit.tickedHere` is a set of IDs.

**Ready for richer items.** An item's notes, reminders or other data can
refer to it by list and ID. A note file for an item would link back with
`[[List#^id]]`. Moving an item to another list keeps its ID unless the
target list already uses it.
