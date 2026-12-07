# Imports (Planned)

Bringing lists in from other note-taking apps, so moving to Tick doesn't
mean retyping. The first source is **Samsung Notes**, for a beta tester.

## Shape

Every import goes through the same three steps. Each source only adds the
first one.

1. **Read**: a source turns the files it's given into plain notes: a
   title, an optional folder, dates when known, and the note's lines.
2. **Turn into items**: checklist lines become items, done or not.
   Other lines are handled by a choice made at import (see Open).
3. **Write**: each note becomes a list in `Tick/Lists/`, or is added to an
   existing list. A name already in use gets " 2" and so on, as the
   version 2 move does. Nothing in the vault is changed until the preview
   is agreed to.

Before anything is written, a **preview** lists the lists to be made and
how many items each will have, and flags anything left out (drawings,
images, notes with no text).

In code: a `NoteSource` interface (`read(files) → List<ImportedNote>`),
one class per source, and an `ImportCubit` for picking files, the preview
and writing. Sources are tested with fixture files, the rest with
`InMemoryVaultRepository`.

## Samsung Notes

**Getting the files out.** In Samsung Notes: select notes, **Save as
file**, **Samsung Notes file**. Each note becomes one `.sdocx` file.
Samsung Notes can also save as text, PDF, Word, PowerPoint or an image.

- **Folders aren't kept** in the saved files. To keep them, save each
  folder's notes into a folder of the same name and zip them. Obsidian's
  importer asks for the same.
- **Locked notes** must be unlocked before saving.

**Reading `.sdocx`.** It's a ZIP archive with the note's text, page
layout and pen strokes inside. The format isn't published, but it has been
worked out by others:

- **Obsidian Importer** (official plugin) imports `.sdocx` to markdown.
  It doesn't keep checklist ticks: every item comes in unchecked.
  Drawings become an SVG, and text boxes and placed images are left out.
- **`sdocx`** (twangodev, Rust, GPL-3.0) includes notes on the format.
  Read it for reference only: GPL code can't be copied into Tick.

**Two ways in, cheapest first:**

1. **Text export (`.txt`).** Every note's text, no formatting. It's
   unclear whether checklist lines come out marked, so check this with a
   real export first. It needs no `.sdocx` parsing.
2. **`.sdocx`.** Keeps more, such as checklist lines and maybe dates, but
   means writing and keeping up a parser for an unpublished format.

Plan: start with text, then add `.sdocx` if text loses too much.

## Steps

1. Get a few real exports from the beta tester: the same notes as
   `.sdocx` and `.txt`, including a checklist with some items ticked.
2. Build the shared steps (read, turn into items, preview, write) with a
   plain text and markdown source.
3. Add the Samsung Notes text source, then `.sdocx` if needed.
4. Add more sources later on the same shape.

## Open

- **Lines that aren't checklist items**: make them items, skip them, or
  keep them as text in the list file (Tick leaves unknown lines alone).
- **One list per note, or several notes into one list.**
- **Where import lives**: vault settings, or a choice when making a list.
- **Android**: the tester is on a Samsung phone, so import has to work on
  Android. Linking folders is iOS-only today, so files would come in
  through a file picker or the share sheet.
- **Dates**: whether `added` can come from the note's dates, or is set to
  the import time.
