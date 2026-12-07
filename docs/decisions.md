# Decisions

Newest first.

## 2026-12-07: Command dots and system buttons

- The pad has two kinds of cell. **Command dots** select (short), lock in
  a layer (medium), edit (long), and trigger on letting go. **System
  buttons** (lists, settings) have a quick action (let go after a short
  rest, or tap) and a hold action (medium).
- Pad feel is one `PadFeel` passed whole to the pad, split into
  `DotFeel` and `ButtonFeel`, with a section each in the settings.
- The pad reports `ButtonPressed(button, press)`; the home screen decides
  what each press does. Settings: quick opens the list's tab, hold the
  App tab.
- The saved pad feel changed shape (`"dot"` and `"button"` sections). Old
  values aren't carried over: it's device-only and Tick is in beta.

**Why:** The buttons are for getting around the app, not for building
chains, so they shouldn't borrow the dots' timings. Reporting presses
rather than actions keeps the pad generic, as with chains, and leaves
room for more buttons and hold actions.

## 2026-12-07: Layered commands: a generic pad, typed targets

- The pad's engine knows only layers of dots. A command can pick a
  **target**, and a medium hold on its last dot locks in a layer of the
  **actions** that take that kind of target.
- Letting go on a target without picking an action runs its default
  (Open, for a list).
- Actions sit on the **same dots for every target of a kind** (A). Extras
  per target, on the free dots (C), are kept for later; the saved shape
  leaves room for them.
- The layer hold is a mark partway along the edit ring, and a Pad feel
  setting (default 400 ms, always at least 100 ms before editing).
- No vault update for existing Open and Add commands: Tick is in beta
  with no users yet, so they stay as they are.

**Why:** A generic engine lets new targets (views, items) and actions
plug in without touching the gesture code. Fixed dots per action keep the
movement for "add" the same for every list, which is what makes a
gesture pad fast. One ring with a mark keeps a single hold on the dot,
rather than a new gesture to learn.

## 2026-12-07: Colors by role, palettes per vault, light and dark per device

- Every color comes from a Material color role. `ColorRole` lists the
  ones Tick uses, and a `TickPalette` (an accent, plus roles set by hand
  for light and dark) sets them.
- The palette is saved in the vault's `.tick/app.json`. Light, dark or
  system is saved per device.
- Sheets take their colors from the theme, not when they open, so they
  follow a change while open.

**Why:** One place for every color makes custom themes a matter of
saving palettes. Colors are part of a vault's look, so they go with the
vault. Light or dark depends on the device and the time of day, so each
device keeps its own.

## 2026-12-07: Lists have icons

- `tick-icon` in the list's frontmatter: an emoji or one of the built-in
  icons, the same choice as commands. The symbol model, view and picker
  are shared (`AppSymbol`, `SymbolView`, `SymbolPicker`).
- Shown beside the title on the home screen, in the list picker and in
  search. A new command for a list starts with that list's icon.
- The list picker shows names straight away and icons once every list is
  read. That read doesn't give items IDs, so opening the picker never
  writes files.

## 2026-12-07: Every item has an ID (version 4)

- Each item ends with an Obsidian block ID (`^t3k9a2`), 6 random letters
  and digits, unique within its list.
- Tick finds items only by ID, with no fallback to position or text.
- Items without one (written in another app) get one when Tick reads the
  list, which saves it straight away. Version 4 gives every existing item
  one.

**Why:** One way to find an item is simpler and more reliable than a
fallback. IDs also let items share text, move between lists, and later
carry notes and reminders that point at them.

## 2026-12-04: Hide done lives in frontmatter (version 3)

- `tick-hide-done: true` in the list's frontmatter, written only when on.
- `tick-filter` stays specced, not built, until criteria are designed.
- The per-list map in `.tick/lists.json` is gone; `lists.json` holds only
  the default list.

## 2026-12-04: Decisions in cubits, effects for the screen

Anything with an event and a change of state lives in a cubit (Cubits, not
Blocs with events, like the rest of the app). Sheets and messages are
one-off effects in the cubit's state, carried out by the screen and then
cleared; no extra package.

## 2026-12-04: Lists move to `Tick/Lists/` (version 2)

- Lists in a linked vault's own `Inbox.md` and `Lists/` move too, after
  the update prompt says which ones.
- A move never overwrites: if the target holds something else, the moving
  list takes a free name ("Inbox 2.md").
- The old `Lists/` folder is left in place, since vaults can't delete
  folders yet; it's empty unless it held other files.

## 2026-12-04: Vault versions

- Version 1 is the `.tick/` split alone; the move to `Tick/Lists/` is
  version 2, and "hide done" moving to frontmatter is version 3. Small
  steps, each one migration.
- A vault older than this Tick but with nothing to change is stamped
  without asking, so new and empty vaults (an Obsidian vault opened for the
  first time) don't get the prompt.
- A vault from a newer Tick won't open, rather than risk undoing that
  version's changes.
- `.tick/app.json` isn't created until it has something in it.

## 2026-12-04: Vault layout, list settings and views

- `.tick/` holds one file per section: `settings.json` (version),
  `app.json`, `lists.json`, `commands.json`.
- `.tick/settings.json` carries a layout `version`. An older or missing
  version means the vault is out of date: Tick asks, then migrates.
- Lists and views live under one folder: `Tick/Lists/` and `Tick/Views/`.
  The Inbox moves into `Tick/Lists/`.
- A list's settings live in its frontmatter, under `tick-` keys:
  `tick-hide-done` and `tick-filter` (separate from each other).
- The default list stays a vault setting (`.tick/lists.json`), toggled from
  a list's settings.
- Pad feel stays per device. `app.json` is for vault-wide settings such as
  a theme. The pad settings should say they're per device.
- A list's filter filters that list. Views gather items across lists and
  apply only their own settings.
- A view's frontmatter names the lists it draws from; its body is empty;
  it shows items grouped by list, in list order.
- Views can be the default, can be opened by commands, and appear in the
  list picker.
- Views can check for outside changes less often than single lists.

**Why:** Settings that belong to a list should move with its file, and be
visible in Obsidian. Per-section files keep sync conflicts small. A
version makes every later layout change a migration rather than a guess.

## 2026-12-04: Lists button replaces search on the pad

Search needs a new place; its code is kept.

## 2026-12-03: Linked folders

Any folder can be opened as a vault through a security-scoped bookmark,
with a 2-second modified-time check for outside changes.
