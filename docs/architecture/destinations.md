# Destinations (Planned, on hold)

**Status:** proposed on 2026-12-07 and put on hold. Nothing here is built
yet.

## Why

Tick is about speed, so any sheet someone opens often should be one
gesture away. For that, every sheet has to be designed so that an
action or command can open it directly, down to a tab or a section. An
example is opening settings straight to pad feel.

## Where things stand

- There are 14 sheets, and each has its own `show…Sheet` function.
- The home screen opens six of them, each through its own `HomeEffect`
  (`OpenSettingsSheet`, `OpenListPicker`, `OpenSearchSheet`…).
- The rest open only from a tile in another sheet. Pad feel, Colors and
  Commands open from Settings → App, for example.
- Commands can reach three: Open list, Add to list and Create list.
- One small step is built. Settings can open on a given tab
  (`SettingsTab`), and holding the pad's settings dot opens the App tab.
  That's the first piece of the idea below, done as a one-off.

## The idea

1. **One `Destination` type.** It's a sealed class with a case for every
   place: `Settings(tab, section?)`, `PadFeel`, `Colors`, `Commands`,
   `ListPicker`, `Search`, `NewList`, `Capture(list)`, `ListView(list)`,
   `ItemDetails(list, itemId)`, and so on.
2. **Sections.** A section is a named spot inside a sheet or tab, such as
   the App tab's command pad section or a list's icon. The sheet scrolls
   to it and briefly highlights it.
3. **One opener.** `open(context, destination)` maps each destination to
   its sheet. It also handles what the sheet returns: it shows a list
   that was picked and follows a list that was deleted. The home screen's
   open effects become one `Go(destination)`, and tiles inside sheets use
   the same opener.
4. **Commands open destinations.** An `OpenAction(destination)` lets a
   command open any destination that can be saved. Destinations convert
   to and from JSON. The list actions (open, add to, create) become
   destinations underneath and keep their JSON.
5. **A rule for new sheets.** Each new sheet gets a `Destination` before
   anything opens it, just as a new color gets a `ColorRole` first.

## Phases

1. `Destination`, the opener, settings tabs and sections, and the home
   screen moved to `Go`.
2. "Open…" in the command action picker.
3. The existing list actions rebuilt on destinations.

## Open questions

- When a command opens a sheet that normally sits on top of settings, such
  as pad feel, does it open on its own (closing it returns to the list) or
  with settings underneath? The recommendation is on its own.
- Which destinations a command can save. Ones that need something that
  exists only right now, such as an item's details or a delete
  confirmation, would stay out of the command picker.
