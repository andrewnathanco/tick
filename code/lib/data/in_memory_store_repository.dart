import 'package:tick/data/store_repository.dart';

/// A store kept in memory, for tests and previews.
class InMemoryStoreRepository implements StoreRepository {
  InMemoryStoreRepository([Map<String, String> files = const {}])
    : _files = {
        for (final entry in files.entries)
          normalizeStorePath(entry.key): entry.value,
      };

  final Map<String, String> _files;

  /// A copy of every file, by path.
  Map<String, String> get files => Map.of(_files);

  @override
  Future<List<String>> list([String folder = '']) async {
    final prefix = normalizeStorePath(folder, allowEmpty: true);
    return [
      for (final path in _files.keys)
        if (_isDirectlyIn(path, prefix) && !_name(path).startsWith('.')) path,
    ]..sort();
  }

  @override
  Future<bool> exists(String path) async =>
      _files.containsKey(normalizeStorePath(path));

  @override
  Future<String> read(String path) async {
    final key = normalizeStorePath(path);
    final contents = _files[key];
    if (contents == null) throw StoreFileNotFound(key);
    return contents;
  }

  @override
  Future<void> write(String path, String contents) async {
    _files[normalizeStorePath(path)] = contents;
  }

  @override
  Future<void> delete(String path) async {
    _files.remove(normalizeStorePath(path));
  }

  static bool _isDirectlyIn(String path, String folder) {
    if (folder.isEmpty) return !path.contains('/');
    if (!path.startsWith('$folder/')) return false;
    return !path.substring(folder.length + 1).contains('/');
  }

  static String _name(String path) => path.split('/').last;
}
