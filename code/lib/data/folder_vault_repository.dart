import 'package:tick/data/folder_access.dart';
import 'package:tick/data/vault_repository.dart';

/// A vault in a folder outside the app (a linked vault), such as an
/// Obsidian vault in iCloud Drive, reached through [FolderAccess].
///
/// The folder is opened on first use and stays open. If it can't be
/// opened, each call throws [FolderUnavailable], and the next call tries
/// again.
class FolderVaultRepository implements VaultRepository {
  FolderVaultRepository(
    this._folders,
    this._bookmark, {
    this.onBookmarkChanged,
  });

  final FolderAccess _folders;
  String _bookmark;

  /// Called with a fresh bookmark when iOS gives one, to save in place of
  /// the old. Opening waits for it, and it shouldn't throw.
  final Future<void> Function(String bookmark)? onBookmarkChanged;

  Future<String>? _opening;

  Future<String> get _handle {
    final opening = _opening ??= _open();
    opening.then<void>(
      (_) {},
      onError: (Object _) {
        // try again next time
        if (identical(_opening, opening)) _opening = null;
      },
    );
    return opening;
  }

  Future<String> _open() async {
    final opened = await _folders.open(_bookmark);
    if (opened.bookmark != _bookmark) {
      _bookmark = opened.bookmark;
      await onBookmarkChanged?.call(opened.bookmark);
    }
    return opened.handle;
  }

  /// Whether the folder can be opened now.
  Future<bool> available() async {
    try {
      await _handle;
      return true;
    } on FolderUnavailable {
      return false;
    }
  }

  /// Lets go of the folder, if it was opened.
  Future<void> close() async {
    final opening = _opening;
    _opening = null;
    if (opening == null) return;
    try {
      await _folders.close(await opening);
    } on FolderUnavailable {
      // never opened
    }
  }

  @override
  Future<List<String>> list([String folder = '']) async => _folders.list(
    await _handle,
    normalizeVaultPath(folder, allowEmpty: true),
  );

  @override
  Future<bool> exists(String path) async =>
      _folders.exists(await _handle, normalizeVaultPath(path));

  @override
  Future<String> read(String path) async {
    final key = normalizeVaultPath(path);
    final text = await _folders.read(await _handle, key);
    if (text == null) throw VaultFileNotFound(key);
    return text;
  }

  @override
  Future<void> write(String path, String contents) async =>
      _folders.write(await _handle, normalizeVaultPath(path), contents);

  @override
  Future<void> delete(String path) async =>
      _folders.delete(await _handle, normalizeVaultPath(path));

  @override
  Future<DateTime?> modified(String path) async =>
      _folders.modified(await _handle, normalizeVaultPath(path));
}
