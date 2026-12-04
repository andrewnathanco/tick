# List files

## Lists (Built)

A list is a markdown file in `Tick/Lists/`, the Inbox included
(`Tick/Lists/Inbox.md`). Each task line is an item:

```markdown
- [ ] Buy milk [added:: 2026-12-03T14:32]
- [x] Call Sam [added:: 2026-12-02T09:00] [updated:: 2026-12-03T10:15]
```

- `added` and `updated` are Dataview-style inline fields Tick writes; the
  item's text is the line without them.
- Every other line (frontmatter, headings, notes, code blocks, blank lines)
  is kept exactly as written, and unchanged task lines keep their spacing
  and bullet style.

## List settings in frontmatter (Planned)

A list's own settings go in its frontmatter, under `tick-` keys, so they
move with the file (renamed in Tick or in Obsidian) and sit next to the
user's own properties:

```markdown
---
tags: [home]
tick-hide-done: true
tick-filter: []
---
- [ ] Buy milk
```

- `tick-hide-done`: a checkbox in Obsidian's properties.
- `tick-filter`: a list of criteria, as strings. Their syntax is
  [still open](../open-questions.md).
- Tick edits only its own `tick-` lines, leaving every other line as it
  was, and adds the `---` block when there isn't one. It reads with the
  `yaml` package.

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

## Item identity (Open)

Changes find an item by its file, its position, and a check that it's
still the same item. That breaks down once items can share a name or move
between lists, and views make it matter more. Obsidian block IDs
(`- [ ] Buy milk ^t3k9a`) would give each item a stable ID. See
[open questions](../open-questions.md).
