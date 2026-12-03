import 'package:tick/data/vault_repository.dart';

/// A vault kept in memory, for tests and previews.
class InMemoryVaultRepository implements VaultRepository {
  InMemoryVaultRepository([Map<String, String> files = const {}])
    : _files = {
        for (final entry in files.entries)
          normalizeVaultPath(entry.key): entry.value,
      };

  final Map<String, String> _files;

  /// A change count per file, standing in for modified times.
  final _changes = <String, int>{};

  /// A copy of every file, by path.
  Map<String, String> get files => Map.of(_files);

  @override
  Future<List<String>> list([String folder = '']) async {
    final prefix = normalizeVaultPath(folder, allowEmpty: true);
    return [
      for (final path in _files.keys)
        if (_isDirectlyIn(path, prefix) && !_name(path).startsWith('.')) path,
    ]..sort();
  }

  @override
  Future<bool> exists(String path) async =>
      _files.containsKey(normalizeVaultPath(path));

  @override
  Future<String> read(String path) async {
    final key = normalizeVaultPath(path);
    final contents = _files[key];
    if (contents == null) throw VaultFileNotFound(key);
    return contents;
  }

  @override
  Future<void> write(String path, String contents) async {
    final key = normalizeVaultPath(path);
    _files[key] = contents;
    _changes[key] = (_changes[key] ?? 0) + 1;
  }

  @override
  Future<void> delete(String path) async {
    final key = normalizeVaultPath(path);
    _files.remove(key);
    _changes[key] = (_changes[key] ?? 0) + 1;
  }

  @override
  Future<DateTime?> modified(String path) async {
    final key = normalizeVaultPath(path);
    if (!_files.containsKey(key)) return null;
    return DateTime.fromMillisecondsSinceEpoch(_changes[key] ?? 0);
  }

  static bool _isDirectlyIn(String path, String folder) {
    if (folder.isEmpty) return !path.contains('/');
    if (!path.startsWith('$folder/')) return false;
    return !path.substring(folder.length + 1).contains('/');
  }

  static String _name(String path) => path.split('/').last;
}
