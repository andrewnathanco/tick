import 'dart:io';

import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/local_vault_repository.dart';
import 'package:tick/data/vault_repository.dart';
import 'package:tick/models/vault.dart';

/// The vault to open at launch, from [vaults] (sorted, as from
/// [VaultsRepository.list]): the one with id [lastId] if it's still there,
/// else the only vault, else none, to ask.
Vault? pickStartVault(List<Vault> vaults, String? lastId) {
  for (final vault in vaults) {
    if (vault.id == lastId) return vault;
  }
  return vaults.length == 1 ? vaults.single : null;
}

/// The vaults on this device: one folder each, inside [root].
///
/// A vault's id is its folder name, which is also its display name.
class VaultsRepository {
  VaultsRepository(this.root);

  /// The folder that holds every vault's folder.
  final Directory root;

  /// Every vault, sorted by name ignoring case. Hidden folders and loose
  /// files are left out. Empty if [root] doesn't exist yet.
  Future<List<Vault>> list() async {
    if (!await root.exists()) return [];
    final vaults = [
      await for (final entity in root.list(followLinks: false))
        if (entity is Directory)
          if (entity.uri.pathSegments.where((s) => s.isNotEmpty).last
              case final name when !name.startsWith('.'))
            Vault(id: name, name: name),
    ];
    return vaults
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Creates a vault called [name], with an empty Inbox.
  ///
  /// Throws [ArgumentError] if the name is empty, contains `/` or `\`, starts
  /// with `.`, or another vault has that name (ignoring case).
  Future<Vault> create(String name) async {
    final clean = name.trim();
    if (clean.isEmpty ||
        clean.startsWith('.') ||
        clean.contains('/') ||
        clean.contains(r'\')) {
      throw ArgumentError.value(name, 'name', 'is not a valid vault name');
    }
    final taken = (await list()).any(
      (vault) => vault.name.toLowerCase() == clean.toLowerCase(),
    );
    if (taken) {
      throw ArgumentError.value(name, 'name', 'is already used by a vault');
    }

    final vault = Vault(id: clean, name: clean);
    await filesOf(vault).write(ListsRepository.inboxPath, '');
    return vault;
  }

  /// Permanently deletes [vault]'s folder and everything in it. Does nothing
  /// if it doesn't exist.
  ///
  /// Throws [ArgumentError] if the vault's id isn't a plain folder name, so a
  /// bad id can never delete anything outside its own folder.
  Future<void> delete(Vault vault) async {
    final id = vault.id;
    if (id.trim().isEmpty ||
        id.startsWith('.') ||
        id.contains('/') ||
        id.contains(r'\')) {
      throw ArgumentError.value(id, 'vault.id', 'is not a vault folder');
    }
    final folder = Directory('${root.path}/$id');
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  /// Access to [vault]'s files.
  VaultRepository filesOf(Vault vault) =>
      LocalVaultRepository(Directory('${root.path}/${vault.id}'));
}
