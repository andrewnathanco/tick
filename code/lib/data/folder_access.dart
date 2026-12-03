import 'package:flutter/services.dart';

/// A folder the user picked, and the saved permission to open it again.
typedef PickedFolder = ({String name, String bookmark});

/// A folder opened with [FolderAccess.open]: the [handle] the other calls
/// take, and the [bookmark] to save from now on (iOS sometimes gives a fresh
/// one).
typedef OpenedFolder = ({String handle, String bookmark});

/// Access to folders outside the app, such as an Obsidian vault in iCloud
/// Drive. On iOS, [ChannelFolderAccess]; tests use a fake.
///
/// Paths are relative to the opened folder and use `/`. Files iCloud hasn't
/// downloaded yet are downloaded when read.
abstract interface class FolderAccess {
  /// Shows the system folder picker. Null if cancelled.
  Future<PickedFolder?> pick();

  /// Opens the folder [bookmark] points to, until [close]. Throws
  /// [FolderUnavailable] if it was moved or deleted, or access was lost.
  Future<OpenedFolder> open(String bookmark);

  Future<void> close(String handle);

  /// Paths of the files directly in [folder] (not hidden, not in
  /// subfolders), sorted. Empty if the folder doesn't exist.
  Future<List<String>> list(String handle, String folder);

  Future<bool> exists(String handle, String path);

  /// The file's text, or null if there's no file.
  Future<String?> read(String handle, String path);

  /// Replaces the file's text in one go, creating its folders if needed.
  Future<void> write(String handle, String path, String contents);

  /// Does nothing if there's no file.
  Future<void> delete(String handle, String path);

  /// When the file last changed, or null if there's no file.
  Future<DateTime?> modified(String handle, String path);
}

/// The folder can't be reached: it was moved or deleted, or Tick lost
/// access to it.
class FolderUnavailable implements Exception {
  const FolderUnavailable(this.message);

  final String message;

  @override
  String toString() => 'FolderUnavailable: $message';
}

/// [FolderAccess] through the iOS app's `VaultFoldersPlugin`.
class ChannelFolderAccess implements FolderAccess {
  const ChannelFolderAccess();

  static const _channel = MethodChannel('io.pickuptech.tick/folders');

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (error) {
      if (error.code == 'unavailable') {
        throw FolderUnavailable(error.message ?? 'The folder is unavailable');
      }
      rethrow;
    }
  }

  @override
  Future<PickedFolder?> pick() async {
    final picked = await _call<Map<Object?, Object?>>('pick');
    if (picked == null) return null;
    return (
      name: picked['name']! as String,
      bookmark: picked['bookmark']! as String,
    );
  }

  @override
  Future<OpenedFolder> open(String bookmark) async {
    final opened = (await _call<Map<Object?, Object?>>('open', {
      'bookmark': bookmark,
    }))!;
    return (
      handle: opened['handle']! as String,
      bookmark: opened['bookmark']! as String,
    );
  }

  @override
  Future<void> close(String handle) => _call<void>('close', {'handle': handle});

  @override
  Future<List<String>> list(String handle, String folder) async =>
      (await _call<List<Object?>>('list', {
        'handle': handle,
        'path': folder,
      }))!.cast<String>();

  @override
  Future<bool> exists(String handle, String path) async =>
      (await _call<bool>('exists', {'handle': handle, 'path': path}))!;

  @override
  Future<String?> read(String handle, String path) =>
      _call<String>('read', {'handle': handle, 'path': path});

  @override
  Future<void> write(String handle, String path, String contents) =>
      _call<void>('write', {
        'handle': handle,
        'path': path,
        'contents': contents,
      });

  @override
  Future<void> delete(String handle, String path) =>
      _call<void>('delete', {'handle': handle, 'path': path});

  @override
  Future<DateTime?> modified(String handle, String path) async {
    final ms = await _call<int>('modified', {'handle': handle, 'path': path});
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }
}
