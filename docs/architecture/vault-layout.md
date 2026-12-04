# Vault layout

## Target layout

Version 1 has the `.tick/` files; the `Tick/` folders come with version 2.

```
<vault>/
├── .tick/                 Tick's vault-wide settings, one file per section
│   ├── settings.json      {"version": 1} — which layout this vault is on
│   ├── app.json           vault-wide app settings, e.g. theme (later)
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
`code/lib/data/vault_layout.dart`.

Opening a vault checks its version before anything else in it is read:

| Vault's version | What happens |
| --- | --- |
| This Tick's | Opens. |
| Older, with something to change | "… is out of date": **Update vault** or **Choose another vault**. Nothing changes until the user agrees. |
| Older, with nothing to change (a new or empty vault) | Stamped with this version and opened, without asking. |
| Newer | "… needs a newer Tick": it can't be opened. |
| Can't be read | Says so, with **Try again**. |

Each version step is one migration (`VaultMigration`), run in order. The
version is saved after each step, so an upgrade cut off partway carries on
from there. Each step must be safe to run again. New vaults are stamped
with the current version when created.

| Version | Change | Status |
| --- | --- | --- |
| 1 | `defaultList` (and each list's filter, `lists`) move from `.tick/settings.json` to `.tick/lists.json`; `settings.json` keeps `version`, and any keys it doesn't know. | Built |
| 2 | `Inbox.md` → `Tick/Lists/Inbox.md`, `Lists/*` → `Tick/Lists/*`; list paths in commands and the default list rewritten to match. | Planned |
| 3 | Each list's "hide done" moves from `.tick/lists.json` to its frontmatter (`tick-hide-done`). | Planned |

## Before versions (version 0)

```
<vault>/
├── .tick/
│   ├── settings.json      {"defaultList": "…", "lists": {path: {"filter": …}}}
│   └── commands.json
├── Inbox.md
└── Lists/
```
