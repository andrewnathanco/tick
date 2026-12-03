import 'dart:io';

import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/local_store_repository.dart';
import 'package:tick/data/store_repository.dart';
import 'package:tick/models/store.dart';

/// The stores on this device: one folder each, inside [root].
///
/// A store's id is its folder name, which is also its display name.
class StoresRepository {
  StoresRepository(this.root);

  /// The folder that holds every store's folder.
  final Directory root;

  /// Every store, sorted by name ignoring case. Hidden folders and loose
  /// files are left out. Empty if [root] doesn't exist yet.
  Future<List<Store>> list() async {
    if (!await root.exists()) return [];
    final stores = [
      await for (final entity in root.list(followLinks: false))
        if (entity is Directory)
          if (entity.uri.pathSegments.where((s) => s.isNotEmpty).last
              case final name when !name.startsWith('.'))
            Store(id: name, name: name),
    ];
    return stores
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Creates a store called [name], with an empty Inbox.
  ///
  /// Throws [ArgumentError] if the name is empty, contains `/` or `\`, starts
  /// with `.`, or another store has that name (ignoring case).
  Future<Store> create(String name) async {
    final clean = name.trim();
    if (clean.isEmpty ||
        clean.startsWith('.') ||
        clean.contains('/') ||
        clean.contains(r'\')) {
      throw ArgumentError.value(name, 'name', 'is not a valid store name');
    }
    final taken = (await list()).any(
      (store) => store.name.toLowerCase() == clean.toLowerCase(),
    );
    if (taken) {
      throw ArgumentError.value(name, 'name', 'is already used by a store');
    }

    final store = Store(id: clean, name: clean);
    await filesOf(store).write(ListsRepository.inboxPath, '');
    return store;
  }

  /// Access to [store]'s files.
  StoreRepository filesOf(Store store) =>
      LocalStoreRepository(Directory('${root.path}/${store.id}'));
}
