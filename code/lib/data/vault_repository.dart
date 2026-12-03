/// Reads and writes the files of one vault.
///
/// Paths are relative to the vault's folder and use `/`, e.g. `Inbox.md` or
/// `Lists/Groceries.md`. Implementations: [LocalVaultRepository] for a folder
/// in the app's own folder, `FolderVaultRepository` for a folder elsewhere
/// (such as an Obsidian vault in iCloud Drive), [InMemoryVaultRepository]
/// for tests.
abstract interface class VaultRepository {
  /// Paths of the files directly in [folder] (not in subfolders), sorted.
  /// Hidden files (names starting with `.`) are left out. An empty list if
  /// the folder doesn't exist.
  Future<List<String>> list([String folder = '']);

  Future<bool> exists(String path);

  /// The contents of [path]. Throws [VaultFileNotFound] if there's no file.
  Future<String> read(String path);

  /// Replaces the contents of [path], creating the file and its folders if
  /// needed. A reader never sees a half-written file.
  Future<void> write(String path, String contents);

  /// Deletes [path]. Does nothing if it doesn't exist.
  Future<void> delete(String path);

  /// When [path] last changed, or null if there's no file. Used to notice
  /// changes made outside Tick.
  Future<DateTime?> modified(String path);
}

class VaultFileNotFound implements Exception {
  const VaultFileNotFound(this.path);

  final String path;

  @override
  String toString() => 'VaultFileNotFound: $path';
}

/// Checks that [path] is a relative path inside the vault, and returns it
/// with any leading or trailing `/` removed.
///
/// Throws [ArgumentError] for an empty path, an absolute path, or one that
/// uses `..` to leave the vault.
String normalizeVaultPath(String path, {bool allowEmpty = false}) {
  if (path.startsWith('/') || path.contains('\\')) {
    throw ArgumentError.value(path, 'path', 'must be relative and use /');
  }
  final parts = path.split('/').where((part) => part.isNotEmpty).toList();
  if (parts.any((part) => part == '..' || part == '.')) {
    throw ArgumentError.value(path, 'path', 'must stay inside the vault');
  }
  if (parts.isEmpty && !allowEmpty) {
    throw ArgumentError.value(path, 'path', 'must not be empty');
  }
  return parts.join('/');
}
