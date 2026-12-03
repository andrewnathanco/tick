/// Reads and writes the files of one store.
///
/// Paths are relative to the store's folder and use `/`, e.g. `Inbox.md` or
/// `Lists/Groceries.md`. Implementations: [LocalStoreRepository] for a folder
/// on the device, [InMemoryStoreRepository] for tests. iCloud and Android
/// folder access will be further implementations.
abstract interface class StoreRepository {
  /// Paths of the files directly in [folder] (not in subfolders), sorted.
  /// Hidden files (names starting with `.`) are left out. An empty list if
  /// the folder doesn't exist.
  Future<List<String>> list([String folder = '']);

  Future<bool> exists(String path);

  /// The contents of [path]. Throws [StoreFileNotFound] if there's no file.
  Future<String> read(String path);

  /// Replaces the contents of [path], creating the file and its folders if
  /// needed. A reader never sees a half-written file.
  Future<void> write(String path, String contents);

  /// Deletes [path]. Does nothing if it doesn't exist.
  Future<void> delete(String path);
}

class StoreFileNotFound implements Exception {
  const StoreFileNotFound(this.path);

  final String path;

  @override
  String toString() => 'StoreFileNotFound: $path';
}

/// Checks that [path] is a relative path inside the store, and returns it
/// with any leading or trailing `/` removed.
///
/// Throws [ArgumentError] for an empty path, an absolute path, or one that
/// uses `..` to leave the store.
String normalizeStorePath(String path, {bool allowEmpty = false}) {
  if (path.startsWith('/') || path.contains('\\')) {
    throw ArgumentError.value(path, 'path', 'must be relative and use /');
  }
  final parts = path.split('/').where((part) => part.isNotEmpty).toList();
  if (parts.any((part) => part == '..' || part == '.')) {
    throw ArgumentError.value(path, 'path', 'must stay inside the store');
  }
  if (parts.isEmpty && !allowEmpty) {
    throw ArgumentError.value(path, 'path', 'must not be empty');
  }
  return parts.join('/');
}
