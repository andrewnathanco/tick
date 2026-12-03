import 'dart:io';

import 'package:tick/data/vault_repository.dart';

/// A vault kept in a folder on the device.
class LocalVaultRepository implements VaultRepository {
  LocalVaultRepository(this.root);

  /// The vault's folder.
  final Directory root;

  File _file(String path) => File('${root.path}/${normalizeVaultPath(path)}');

  @override
  Future<List<String>> list([String folder = '']) async {
    final relative = normalizeVaultPath(folder, allowEmpty: true);
    final dir = Directory(
      relative.isEmpty ? root.path : '${root.path}/$relative',
    );
    if (!await dir.exists()) return [];

    final paths = <String>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      if (name.startsWith('.')) continue;
      paths.add(relative.isEmpty ? name : '$relative/$name');
    }
    return paths..sort();
  }

  @override
  Future<bool> exists(String path) => _file(path).exists();

  @override
  Future<String> read(String path) async {
    final file = _file(path);
    try {
      return await file.readAsString();
    } on PathNotFoundException {
      throw VaultFileNotFound(normalizeVaultPath(path));
    }
  }

  @override
  Future<void> write(String path, String contents) async {
    final file = _file(path);
    await file.parent.create(recursive: true);

    // write to a temporary file, then swap it in, so the file is never
    // half-written (for example if the app is killed mid-write, or a sync
    // service reads it at the wrong moment)
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(contents, flush: true);
    await temp.rename(file.path);
  }

  @override
  Future<void> delete(String path) async {
    final file = _file(path);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<DateTime?> modified(String path) async {
    final stat = await _file(path).stat();
    return stat.type == FileSystemEntityType.notFound ? null : stat.modified;
  }
}
