# Product

Tick is a list-keeping app for capturing things that pop into your head
through the day, quickly. Think Things, kept as plain markdown like Obsidian.

## Ideas behind it

- **Fast capture first.** The command pad turns a thumb movement into an
  action (open a list, add to one) without hunting through menus.
- **Your files, readable anywhere.** A vault is a folder of markdown files.
  Everything Tick writes should read sensibly in Obsidian, and edits made
  there should come back into Tick.
- **Tick's settings stay out of the way.** Vault-wide settings live in a
  hidden `.tick` folder; a list's own settings live in its frontmatter,
  under `tick-` keys, next to anything else the user keeps there.
- **Sync is the vault's job.** Tick reads and writes files; iCloud,
  Obsidian Sync or similar move them between devices. Tick notices changes
  made elsewhere and reloads.
