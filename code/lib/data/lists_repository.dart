import 'package:tick/data/task_list_format.dart';
import 'package:tick/data/vault_repository.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/models/list_options.dart';
import 'package:tick/models/list_ref.dart';

export 'package:tick/models/list_ref.dart';

/// There's no item with the ID the caller had: the file changed in the
/// meantime (the item was deleted on another device, say).
class ListItemChanged implements Exception {
  const ListItemChanged(this.path, this.id);

  final String path;
  final String id;

  @override
  String toString() => 'ListItemChanged: ^$id in $path';
}

/// The vault's lists, all in the `Tick/Lists` folder: the Inbox, where
/// quick capture goes, and named lists. Each is a markdown file of tasks.
///
/// Every item has an ID ([TaskItem.id]), and changes find items by it. A
/// list read with items that have none (added in Obsidian, say), or share
/// one, is given IDs and saved straight away; every save checks the same.
class ListsRepository {
  /// [now] gives the time items are stamped with, and [newId] new item IDs;
  /// tests pass fixed ones.
  ListsRepository(
    this._vault, {
    DateTime Function()? now,
    String Function()? newId,
  }) : _now = now ?? DateTime.now,
       _newId = newId ?? TaskList.randomId;

  final VaultRepository _vault;
  final DateTime Function() _now;
  final String Function() _newId;

  static const inboxPath = ListRef.inboxPath;
  static const listsFolder = ListRef.folder;

  /// Changes are queued so quick successive edits (two items captured in a
  /// row) never read the same file and overwrite each other.
  Future<void> _queue = Future.value();

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// The Inbox first (even before its file exists), then the other lists,
  /// sorted by name ignoring case.
  Future<List<ListRef>> lists() async {
    final named = [
      for (final path in await _vault.list(listsFolder))
        if (path.toLowerCase().endsWith('.md') && path != inboxPath)
          ListRef.fromPath(path),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return [ListRef.inbox, ...named];
  }

  /// Whether there's a list at [path]. The Inbox always counts, even before
  /// its file exists.
  Future<bool> hasList(String path) async =>
      path == inboxPath || await _vault.exists(path);

  /// When the list's file last changed, or null if there's no file. Doesn't
  /// wait for queued changes: it's for noticing edits made outside Tick.
  Future<DateTime?> modified(String path) => _vault.modified(path);

  /// The list at [path], or an empty list if its file doesn't exist yet.
  /// Items without IDs are given them, and the file saved.
  ///
  /// Waits for changes already queued, so it never shows a list from just
  /// before an edit was saved.
  Future<TaskList> read(String path) => _serialized(() => _read(path));

  /// [read] without waiting: for use inside the queue, which would
  /// otherwise wait on itself.
  Future<TaskList> _read(String path) async {
    if (!await _vault.exists(path)) return TaskList.empty();
    final list = TaskList.parse(await _vault.read(path));
    if (!list.needsIds) return list;
    final stamped = list.withIds(_newId);
    await _vault.write(path, stamped.toMarkdown());
    return stamped;
  }

  /// Adds [text] to the bottom of the list at [path], creating the file if
  /// needed. Returns the updated list.
  Future<TaskList> addItem(String path, String text) async {
    if (text.trim().isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be empty');
    }
    return _update(path, (list) => _add(list, text, _now()));
  }

  /// Adds each of [texts] to the bottom of the list at [path], in order, in
  /// a single save. Throws [ArgumentError] if there are none or any is
  /// empty, without adding any.
  Future<TaskList> addItems(String path, List<String> texts) async {
    if (texts.isEmpty || texts.any((text) => text.trim().isEmpty)) {
      throw ArgumentError.value(texts, 'texts', 'must all have text');
    }
    return _update(path, (list) {
      final now = _now();
      return texts.fold(list, (list, text) => _add(list, text, now));
    });
  }

  TaskList _add(TaskList list, String text, DateTime now) {
    final taken = {for (final item in list.items) ?item.id};
    var id = _newId();
    while (taken.contains(id)) {
      id = _newId();
    }
    return list.addItem(text, now: now, id: id);
  }

  /// Checks or unchecks the item with [id]. Throws [ListItemChanged] if
  /// there's none (it was deleted elsewhere, say).
  Future<TaskList> setDone(String path, String id, bool done) => _update(
    path,
    (list) => list.setDone(_find(path, list, id), done, now: _now()),
  );

  /// Removes the item with [id]. Throws [ListItemChanged] if there's none.
  ///
  /// Returns the updated list, and the line removed, exactly as written, and
  /// where it was, for [insertLine] to put back.
  Future<({TaskList list, String line, int index})> removeItem(
    String path,
    String id,
  ) async {
    late String line;
    late int index;
    final list = await _update(path, (list) {
      index = _find(path, list, id);
      line = list.lineOf(index);
      return list.removeItem(index);
    });
    return (list: list, line: line, index: index);
  }

  /// Puts back a [line] that [removeItem] took out, as item [index] (or at
  /// the bottom, if the list is now shorter), exactly as it was written:
  /// indent, bullet and fields included. Used to undo a delete.
  Future<TaskList> insertLine(String path, int index, String line) =>
      _update(path, (list) => list.insertLine(index, line));

  /// Changes the text of the item with [id], keeping its ID. Throws
  /// [ListItemChanged] if there's none, and [ArgumentError] if [text] is
  /// empty.
  Future<TaskList> editItem(String path, String id, String text) async {
    if (text.trim().isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be empty');
    }
    return _update(
      path,
      (list) => list.editItem(_find(path, list, id), text, now: _now()),
    );
  }

  /// Why [name] can't be used for a list, or null if it can.
  ///
  /// A name can't be empty, start with `.` (hidden files) or contain `/` or
  /// `\` (folders). It also can't match one of [existing], ignoring case;
  /// [renaming] is left out of that check, so a list can keep its name or
  /// change only its case.
  static String? nameProblem(
    String name, {
    Iterable<ListRef> existing = const [],
    ListRef? renaming,
  }) {
    final clean = name.trim();
    if (clean.isEmpty) return 'Enter a name';
    if (clean.startsWith('.')) return 'Names can\'t start with "."';
    if (clean.contains('/') || clean.contains(r'\')) {
      return 'Names can\'t contain / or \\';
    }
    final taken = existing.any(
      (list) =>
          list.path != renaming?.path &&
          list.name.toLowerCase() == clean.toLowerCase(),
    );
    if (taken) return 'There\'s already a list called "$clean"';
    return null;
  }

  /// Creates an empty list called [name] in the lists folder.
  ///
  /// Throws [ArgumentError] if [nameProblem] finds a problem with the name.
  Future<ListRef> createList(String name) => _serialized(() async {
    _checkName(name, await lists());
    final ref = ListRef.fromPath('$listsFolder/${name.trim()}.md');
    await _vault.write(ref.path, '');
    return ref;
  });

  /// Renames [list] to [name], keeping its contents. Returns the renamed
  /// list.
  ///
  /// Throws [ArgumentError] for the Inbox, or if [nameProblem] finds a
  /// problem with the name.
  Future<ListRef> renameList(ListRef list, String name) =>
      _serialized(() async {
        if (list.isInbox) {
          throw ArgumentError.value(list, 'list', 'can\'t be renamed');
        }
        _checkName(name, await lists(), renaming: list);
        final renamed = ListRef.fromPath('$listsFolder/${name.trim()}.md');
        if (renamed == list) return list;

        final contents = await _vault.exists(list.path)
            ? await _vault.read(list.path)
            : '';
        // on a case-insensitive disk (the default on iPhone and Mac) a
        // change of case is the same file, so it must go before it's
        // written again; otherwise write first, so nothing is ever lost
        if (renamed.path.toLowerCase() == list.path.toLowerCase()) {
          await _vault.delete(list.path);
          await _vault.write(renamed.path, contents);
        } else {
          await _vault.write(renamed.path, contents);
          await _vault.delete(list.path);
        }
        return renamed;
      });

  /// Hides [path]'s done items, or shows them again, by setting
  /// `tick-hide-done` in its frontmatter (taken out when off). Returns the
  /// updated list.
  Future<TaskList> setHideDone(String path, bool hide) => _update(
    path,
    (list) => list.setProperty(ListOptions.hideDoneKey, hide ? 'true' : null),
  );

  /// Sets [path]'s icon, or takes it out (back to the default) if [icon] is
  /// null, as `tick-icon` in its frontmatter. Returns the updated list.
  Future<TaskList> setIcon(String path, AppSymbol? icon) => _update(
    path,
    (list) => list.setProperty(
      ListOptions.iconKey,
      icon == null ? null : ListOptions.writeIcon(icon),
    ),
  );

  /// The settings in [path]'s frontmatter, or the defaults if there's no
  /// file. Unlike [read], doesn't wait for queued changes or give items
  /// IDs: it's for showing lists' icons, say, without touching their files.
  Future<ListOptions> optionsOf(String path) async {
    if (!await _vault.exists(path)) return const ListOptions();
    return ListOptions.of(TaskList.parse(await _vault.read(path)));
  }

  /// Deletes [list] and everything in it. Throws [ArgumentError] for the
  /// Inbox.
  Future<void> deleteList(ListRef list) => _serialized(() async {
    if (list.isInbox) {
      throw ArgumentError.value(list, 'list', 'can\'t be deleted');
    }
    await _vault.delete(list.path);
  });

  static void _checkName(
    String name,
    List<ListRef> existing, {
    ListRef? renaming,
  }) {
    final problem = nameProblem(name, existing: existing, renaming: renaming);
    if (problem != null) throw ArgumentError.value(name, 'name', problem);
  }

  Future<TaskList> _update(String path, TaskList Function(TaskList) change) =>
      _serialized(() async {
        // a line put back by Undo can bring an ID that's since been used
        final updated = change(await _read(path)).withIds(_newId);
        await _vault.write(path, updated.toMarkdown());
        return updated;
      });

  static int _find(String path, TaskList list, String id) {
    final index = list.indexOf(id);
    if (index == -1) throw ListItemChanged(path, id);
    return index;
  }
}
