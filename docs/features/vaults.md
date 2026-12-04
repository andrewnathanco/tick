# Vaults

## Built

- **Vaults in Tick**: folders in the app's own storage. Shown in the Files
  app on iOS.
- **Linked folders**: any folder picked with "Open Folder" (iCloud Drive,
  an Obsidian vault). Tick keeps a security-scoped bookmark and refreshes
  it when iOS says it's stale. iCloud placeholders are downloaded on read.
- **Removing a linked folder** only unlinks it; its files stay. Deleting a
  vault in Tick deletes its folder.
- **Last vault**: Tick opens the vault used last, if it's still there.
- **Outside changes**: see [Architecture](../architecture/overview.md).

- **Out-of-date vaults.** Opening a vault on an older layout asks before
  upgrading it; one from a newer Tick won't open. See
  [Vault layout](../architecture/vault-layout.md).

## Planned

- **Vault-wide app settings** such as a theme, in `.tick/app.json`.
