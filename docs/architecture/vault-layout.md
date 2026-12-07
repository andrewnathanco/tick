# Vault layout

## Target layout

Built up to `Tick/Lists/` (version 2); `Tick/Views/` comes with views.

```
<vault>/
├── .tick/                 Tick's vault-wide settings, one file per section
│   ├── settings.json      {"version": 1} — which layout this vault is on
│   ├── app.json           vault-wide app settings: the colors ("theme")
│   ├── lists.json         list settings that aren't in a list's file:
│   │                      the default list (more later)
│   └── commands.json      saved commands
├── Tick/
│   ├── Lists/             one markdown file per list, the Inbox included
│   │   ├── Inbox.md
│   │   └── Groceries.md
│   └── Views/             one markdown file per view: frontmatter only
│       └── Today.md
└── …                      everything else in the vault is left alone
```

- **One file per section** in `.tick/`, so a change on one device to
  commands and one on another to the default list don't collide in sync.
- **The default list** (a list or a view) is saved by path in
  `lists.json`. It's toggled from a list's settings, but it's a vault
  setting, so it isn't in the list's frontmatter.
- **Pad feel is not in the vault.** It stays per device, because it
  depends on the hand and the phone. The pad settings should say so.

## Versions and migration (Built)

`.tick/settings.json` holds the vault's layout `version`. A vault without
one is from before versions: version 0. The code is in
`code/lib/data/vault_layout.dart`, with one file per step in
`code/lib/data/vault_migrations/`.

Opening a vault checks its version before anything else in it is read:

| Vault's version | What happens |
| --- | --- |
| This Tick's | Opens. |
| Older, with something to change | "… is out of date", listing what will change (which lists move, say): **Update vault** or **Choose another vault**. Nothing changes until the user agrees. |
| Older, with nothing to change (a new or empty vault) | Stamped with this version and opened, without asking. |
| Newer | "… needs a newer Tick": it can't be opened. |
| Can't be read | Says so, with **Try again**. |

Each version step is one migration (`VaultMigration`), run in order. The
version is saved after each step, so an upgrade cut off partway carries on
from there. Each step must be safe to run again. New vaults are stamped
with the current version when created.

Each step writes out the paths and file formats of its own version in
full, rather than using the app's current constants, so later changes to
the app can't change what an old step does.

The list of changes shown before updating checks each step against the
vault as it is now, so a step that depends on an earlier one can
undercount (version 2 can't see the default list until version 1 has moved
it). Updating always runs every step, so only the list is affected.

| Version | Change | Status |
| --- | --- | --- |
| 1 | `defaultList` (and each list's filter, `lists`) move from `.tick/settings.json` to `.tick/lists.json`; `settings.json` keeps `version`, and any keys it doesn't know. | Built |
| 2 | `Inbox.md` → `Tick/Lists/Inbox.md`, `Lists/*.md` → `Tick/Lists/*.md`; list paths in commands, the default list and each list's settings follow. A file already there with different contents is never overwritten: the moving list takes a free name ("Inbox 2.md"). Non-markdown files in `Lists/` stay put, and the old folder is left behind (empty, if nothing else was in it). | Built |
| 3 | Each list's "hide done" moves from `.tick/lists.json` (`"lists": {path: {"filter": …}}`) to its frontmatter (`tick-hide-done: true`). Other per-list keys stay; `lists` goes if nothing's left in it. Lists that are gone are skipped. | Built |
| 4 | Every item in `Tick/Lists/*.md` gets an ID at the end of its line (`^t3k9a2`), and items sharing an ID get new ones. Nothing else in the files changes; lists already done are left alone. See [item IDs](list-files.md#item-ids-built). | Built |

## Before versions (version 0)

```
<vault>/
├── .tick/
│   ├── settings.json      {"defaultList": "…", "lists": {path: {"filter": …}}}
│   └── commands.json
├── Inbox.md
└── Lists/
```
