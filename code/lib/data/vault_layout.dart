import 'dart:convert';

import 'package:tick/data/vault_migrations/give_items_ids.dart';
import 'package:tick/data/vault_migrations/move_hide_done_to_frontmatter.dart';
import 'package:tick/data/vault_migrations/move_lists_into_tick_folder.dart';
import 'package:tick/data/vault_migrations/split_tick_settings.dart';
import 'package:tick/data/vault_repository.dart';

/// Whether a vault's files are laid out the way this version of Tick
/// expects. See `docs/architecture/vault-layout.md`.
enum VaultLayoutStatus {
  /// Ready to open.
  upToDate,

  /// Laid out by an older Tick: it needs upgrading before it can open.
  outOfDate,

  /// Laid out by a newer Tick than this one: opening it could undo that
  /// Tick's changes.
  tooNew,
}

/// One step in upgrading a vault's layout, from the version before [to].
abstract class VaultMigration {
  const VaultMigration();

  /// The version the vault is on once this has run.
  int get to;

  /// Whether this vault has anything for this step to change. A vault
  /// that doesn't (a new one, say) is stamped with the version without
  /// asking.
  Future<bool> needed(VaultRepository vault);

  /// What it will change in this vault, in a sentence, to show before
  /// asking to upgrade.
  Future<String> describe(VaultRepository vault);

  /// Makes the change. Safe to run again if it was cut off halfway.
  ///
  /// It works on paths and files as they were at its version, written out
  /// in full rather than taken from the rest of the app, which moves on.
  Future<void> run(VaultRepository vault);
}

/// The vault's layout version, kept in `.tick/settings.json`, and the
/// upgrades from each version to the next.
///
/// A vault with no version is from before versions began: version 0.
class VaultLayout {
  VaultLayout(this._vault, {this.migrations = defaultMigrations})
    : current = migrations.isEmpty ? 0 : migrations.last.to;

  final VaultRepository _vault;

  /// In order: each one's [VaultMigration.to] is one more than the last.
  final List<VaultMigration> migrations;

  /// The version this Tick lays vaults out as.
  final int current;

  static const defaultMigrations = <VaultMigration>[
    SplitTickSettings(),
    MoveListsIntoTickFolder(),
    MoveHideDoneToFrontmatter(),
    GiveItemsIds(),
  ];

  static const path = '.tick/settings.json';
  static const _versionKey = 'version';

  /// The vault's version: 0 if it has none.
  Future<int> version() async {
    final version = (await readTickJson(_vault, path))[_versionKey];
    return version is int && version >= 0 ? version : 0;
  }

  /// Whether the vault can open as it is. A vault on an older version
  /// that has nothing to upgrade is stamped as current here.
  Future<VaultLayoutStatus> check() async {
    final version = await this.version();
    if (version > current) return VaultLayoutStatus.tooNew;
    if (version == current) return VaultLayoutStatus.upToDate;

    for (final migration in _after(version)) {
      if (await migration.needed(_vault)) return VaultLayoutStatus.outOfDate;
    }
    await stamp();
    return VaultLayoutStatus.upToDate;
  }

  /// What upgrading will change, a sentence for each step with something
  /// to do.
  Future<List<String>> changes() async => [
    for (final migration in _after(await version()))
      if (await migration.needed(_vault)) await migration.describe(_vault),
  ];

  /// Runs every step the vault hasn't had, in order, saving the version
  /// after each so an upgrade cut off partway carries on from there.
  Future<void> upgrade() async {
    final version = await this.version();
    if (version > current) {
      throw StateError('The vault is on version $version, after $current');
    }
    for (final migration in _after(version)) {
      await migration.run(_vault);
      await _writeVersion(migration.to);
    }
  }

  /// Marks the vault as laid out for this Tick, as for a new vault.
  Future<void> stamp() => _writeVersion(current);

  Iterable<VaultMigration> _after(int version) =>
      migrations.where((migration) => migration.to > version);

  Future<void> _writeVersion(int version) async {
    final json = await readTickJson(_vault, path)
      ..[_versionKey] = version;
    await writeTickJson(_vault, path, json);
  }
}

/// A JSON object from one of the `.tick` files. Empty if the file is
/// missing, broken, or not an object.
Future<Map<String, Object?>> readTickJson(
  VaultRepository vault,
  String path,
) async {
  if (!await vault.exists(path)) return {};
  try {
    final json = jsonDecode(await vault.read(path));
    if (json is Map<String, Object?>) return json;
  } on FormatException {
    // a broken file: start over rather than refuse to open the vault
  }
  return {};
}

/// Writes [json] to one of the `.tick` files, indented, as Tick always
/// writes them.
Future<void> writeTickJson(
  VaultRepository vault,
  String path,
  Map<String, Object?> json,
) => vault.write(path, '${const JsonEncoder.withIndent('  ').convert(json)}\n');
