# Architecture overview

Flutter, with state in Bloc/Cubit. The app code is in `code/lib`.

## Layers

| Folder | What's there |
| --- | --- |
| `models/` | Plain values: `ListRef`, `Command` and its actions, `Vault`, `PadFeel`. |
| `data/` | Repositories that read and write files. No widgets. |
| `app/` | App-wide cubits (open vault, vault settings, device settings) and the root widget. |
| `screens/` | One folder per screen or sheet, with its own `cubit/` and `widgets/` where needed. |
| `components/` | Widgets shared across screens. |

## Files and repositories

Everything in a vault goes through `VaultRepository`: list a folder, read,
write, delete, check existence and modified time, by vault-relative path.
There are three:

- `LocalVaultRepository`: a folder in the app's own storage.
- `FolderVaultRepository`: a folder the user picked (iCloud Drive, an
  Obsidian vault), reached through a security-scoped bookmark and the iOS
  `io.pickuptech.tick/folders` channel (`VaultFoldersPlugin.swift`).
- `InMemoryVaultRepository`: for tests.

`VaultLayout` checks a vault's layout version and upgrades it; see
[Vault layout](vault-layout.md).

On top of that, one repository per kind of data: `ListsRepository` (list
files and their items), `CommandsRepository`, `VaultSettingsRepository` (the vault's list settings, `.tick/lists.json`).
`VaultsRepository` finds and creates vaults. `DeviceSettingsRepository`
keeps per-device settings (pad feel, last vault, linked folders) in the
app's own storage, outside every vault.

## State

- `AppCubit`: which vault is open. Opening one recreates the vault's
  repositories and cubits (`_VaultScope` in `app/app.dart`), and gives the
  home screen a fresh key.
- `VaultLayoutCubit`: where opening the vault is up to (checking, out of
  date, upgrading, ready…). Until it's ready, `VaultUpdateScreen` shows
  instead of the home screen.
- `VaultSettingsCubit`, `CommandsCubit`: the open vault's settings and
  commands, loaded once the layout is ready.
- `DeviceSettingsCubit`: pad feel.
- `HomeCubit`: which list the home screen shows, and what each pad
  result, command and change leads to. See [Screens and effects](#screens-and-effects).
- `ListCubit`: one list: loads it, applies changes, and watches its file
  for outside changes. A new one per list shown.

Item changes find their item by index and check it's still the same item;
if the file changed underneath (`ListItemChanged`), the list reloads rather
than change the wrong line.

## Screens and effects

Decisions live in cubits; screens draw state and do what only a widget can
(open sheets, show messages). When a cubit needs one of those, it puts a
one-off **effect** in its state (for the home screen, a sealed
`HomeEffect`: `ShowMessage`, `OpenCapture`, `OpenCommandSheet`…). The screen
listens, marks it handled, carries it out, and reports anything the sheet
returned back to the cubit (a list picked, a command saved).

## Changes made outside Tick

While Tick is in the foreground, the showing list's `ListCubit` checks its
file's modified time every 2 seconds and reloads it if it changed. It also
reloads on returning to the app. If the file was deleted, the list is
marked gone and `HomeCubit` moves to the default list (or the Inbox).

## Planned

- Views need items drawn from several files, so `ListCubit` grows into
  something that loads one or more source lists and shows them in sections.
  See [Views](../features/views.md).
