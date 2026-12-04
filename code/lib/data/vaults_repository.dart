import 'dart:io';
import 'dart:math';

import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/data/folder_access.dart';
import 'package:tick/data/folder_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_layout.dart';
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

/// The vaults on this device: one folder each inside [root], plus linked
/// vaults, folders elsewhere the user picked (such as an Obsidian vault in
/// iCloud Drive).
///
/// A vault in [root] has its folder name as its id and its name. Linked
/// vaults are saved in this device's settings, with an id starting
/// `linked:`; they need [FolderAccess], so without it there are none.
class VaultsRepository {
  VaultsRepository(this.root, {this._folders, this._device});

  /// The folder that holds every vault's folder.
  final Directory root;

  final FolderAccess? _folders;
  final DeviceSettingsRepository? _device;

  /// Linked vaults' files, opened once each.
  final _linkedFiles = <String, FolderVaultRepository>{};

  /// Whether folders elsewhere can be opened as vaults here.
  bool get canLink => _folders != null && _device != null;

  /// Every vault, sorted by name ignoring case. Hidden folders and loose
  /// files in [root] are left out.
  Future<List<Vault>> list() async {
    final vaults = [...await _local(), ...await _linked()];
    return vaults
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<List<Vault>> _linked() async {
    final device = _device;
    if (!canLink || device == null) return [];
    try {
      return await device.readLinkedVaults();
    } catch (_) {
      return []; // unreadable settings: as if none were linked
    }
  }

  Future<List<Vault>> _local() async {
    if (!await root.exists()) return [];
    return [
      await for (final entity in root.list(followLinks: false))
        if (entity is Directory)
          if (entity.uri.pathSegments.where((s) => s.isNotEmpty).last
              case final name when !name.startsWith('.'))
            Vault(id: name, name: name),
    ];
  }

  /// Shows the folder picker, and adds the folder picked as a vault. Null
  /// if cancelled. Throws [StateError] if [canLink] is false.
  Future<Vault?> link() async {
    final folders = _folders;
    final device = _device;
    if (folders == null || device == null) {
      throw StateError('Linking folders isn\'t supported here');
    }
    final picked = await folders.pick();
    if (picked == null) return null;

    final vault = Vault(
      id: '${Vault.linkedPrefix}${_newId()}',
      name: picked.name,
      bookmark: picked.bookmark,
    );
    await device.writeLinkedVaults([...await _linked(), vault]);
    return vault;
  }

  /// Whether [vault]'s folder can be reached now. A linked vault's folder
  /// may have been moved or deleted, or access to it lost.
  Future<bool> isAvailable(Vault vault) async => switch (filesOf(vault)) {
    final FolderVaultRepository files => files.available(),
    _ => Directory('${root.path}/${vault.id}').exists(),
  };

  static String _newId() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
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
    final files = filesOf(vault);
    await files.write(ListsRepository.inboxPath, '');
    await VaultLayout(files).stamp(); // new, so nothing to upgrade
    return vault;
  }

  /// Permanently deletes [vault]'s folder and everything in it. Does nothing
  /// if it doesn't exist.
  ///
  /// A linked vault is only removed from Tick: its folder and files stay
  /// where they are.
  ///
  /// Throws [ArgumentError] if the vault's id isn't a plain folder name, so a
  /// bad id can never delete anything outside its own folder.
  Future<void> delete(Vault vault) async {
    if (vault.isLinked) return _unlink(vault);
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

  Future<void> _unlink(Vault vault) async {
    await _linkedFiles.remove(vault.id)?.close();
    final device = _device;
    if (device == null) return;
    await device.writeLinkedVaults([
      for (final other in await _linked())
        if (other.id != vault.id) other,
    ]);
  }

  /// Access to [vault]'s files.
  VaultRepository filesOf(Vault vault) {
    final bookmark = vault.bookmark;
    if (bookmark == null) {
      return LocalVaultRepository(Directory('${root.path}/${vault.id}'));
    }
    final folders = _folders;
    if (folders == null) {
      throw StateError('Linked vaults aren\'t supported here');
    }
    return _linkedFiles[vault.id] ??= FolderVaultRepository(
      folders,
      bookmark,
      onBookmarkChanged: (fresh) => _saveBookmark(vault.id, fresh),
    );
  }

  /// iOS gave a fresh bookmark for a linked vault: keep it for next time.
  Future<void> _saveBookmark(String id, String bookmark) async {
    final device = _device;
    if (device == null) return;
    try {
      await device.writeLinkedVaults([
        for (final vault in await _linked())
          vault.id == id
              ? Vault(id: id, name: vault.name, bookmark: bookmark)
              : vault,
      ]);
    } catch (_) {
      // the old bookmark still works for now
    }
  }
}
