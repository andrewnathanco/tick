# Risks and edge cases to test

Things that pass in tests but could go wrong on a real device, or with
other apps on the same files. Each has how to try it and what to do if
it goes wrong. Move an entry to **Checked** once it's been tried.

## To test

### Tick gives an ID to a line still being typed in Obsidian

Tick saves an ID as soon as it reads a list that has a line without one
(see [item IDs](architecture/list-files.md#item-ids-built)). Obsidian saves
as you type, and Tick checks an open list every 2 seconds.

- **Risk:** you start an item in Obsidian on your Mac while the same list
  is open in Tick on your phone. Tick can add `^id` to the half-typed line.
  Your next keystrokes then land around the ID, or both devices save the
  file at once and iCloud keeps a conflicting copy.
- **Try:** open the same list in Obsidian on the Mac and in Tick on the
  phone. Type a new item slowly in Obsidian, pausing mid-word. Then look
  for:
  - an ID in the middle of the text;
  - lost keystrokes;
  - a "conflicted copy" file.
- **If it happens:** give lines without IDs one only when Tick changes
  something in that file, instead of as soon as it reads it.

### Updating a linked iCloud vault

The vault updates (versions 1–4) move and rewrite files. In tests they ran
on files in memory, not on a linked iCloud folder.

- **Risk:**
  - iCloud may not have downloaded the files yet.
  - Obsidian may be open on the same vault while the update runs.
  - An update cut off partway is never tried for real.
- **Try:** update an old vault linked from iCloud Drive, with Obsidian
  open on the Mac. Check that:
  - the lists end up in `Tick/Lists`;
  - every item has an ID;
  - no files are duplicated.

### Changing frontmatter in Obsidian

- **Risk:** Tick reads `tick-hide-done` when it reloads the list, and it
  reloads after noticing the file changed. That may not happen when
  Obsidian's properties editor changes the file.
- **Try:** with a list showing in Tick, tick "tick-hide-done" in
  Obsidian's properties. Done items should hide in Tick within a few
  seconds.

## Checked

Nothing yet.
