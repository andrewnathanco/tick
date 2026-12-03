import 'dart:io';

import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/local_vault_repository.dart';
import 'package:tick/data/vault_repository.dart';
import 'package:tick/models/vault.dart';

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

  /// Access to [vault]'s files.
  VaultRepository filesOf(Vault vault) =>
      LocalVaultRepository(Directory('${root.path}/${vault.id}'));
}
