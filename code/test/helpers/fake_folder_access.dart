import 'package:tick/data/folder_access.dart';
import 'package:tick/data/in_memory_vault_repository.dart';

/// Folders outside the app, kept in memory: stands in for the iOS side.
class FakeFolderAccess implements FolderAccess {
  /// Each folder's files, by bookmark.
  final folders = <String, InMemoryVaultRepository>{};

  /// What the folder picker returns next (null: cancelled).
  PickedFolder? nextPick;

  /// Bookmarks whose folders can't be reached.
  final unavailable = <String>{};

  /// Bookmarks iOS replaces with a fresh one when opened.
  final fresh = <String, String>{};

  /// Open folders' bookmarks, by handle.
  final opened = <String, String>{};

  int opens = 0;

  InMemoryVaultRepository _folder(String handle) {
    final bookmark = opened[handle];
    if (bookmark == null) throw const FolderUnavailable('not open');
    return folders[bookmark] ??= InMemoryVaultRepository();
  }

  @override
  Future<PickedFolder?> pick() async => nextPick;

  @override
  Future<OpenedFolder> open(String bookmark) async {
    if (unavailable.contains(bookmark)) {
      throw const FolderUnavailable('moved or deleted');
    }
    final current = fresh[bookmark] ?? bookmark;
    folders[current] ??= folders[bookmark] ?? InMemoryVaultRepository();
    final handle = 'handle ${++opens}';
    opened[handle] = current;
    return (handle: handle, bookmark: current);
  }

  @override
  Future<void> close(String handle) async => opened.remove(handle);

  @override
  Future<List<String>> list(String handle, String folder) =>
      _folder(handle).list(folder);

  @override
  Future<bool> exists(String handle, String path) =>
      _folder(handle).exists(path);

  @override
  Future<String?> read(String handle, String path) async {
    final folder = _folder(handle);
    return await folder.exists(path) ? folder.read(path) : null;
  }

  @override
  Future<void> write(String handle, String path, String contents) =>
      _folder(handle).write(path, contents);

  @override
  Future<void> delete(String handle, String path) =>
      _folder(handle).delete(path);

  @override
  Future<DateTime?> modified(String handle, String path) =>
      _folder(handle).modified(path);
}
