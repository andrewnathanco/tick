import 'package:tick/data/task_list_format.dart';
import 'package:tick/data/vault_repository.dart';
import 'package:tick/models/list_options.dart';
import 'package:tick/models/list_ref.dart';

export 'package:tick/models/list_ref.dart';

/// The item at an index no longer matches what the caller saw, because the
/// file changed in the meantime (for example, edited on another device) and
/// the item can't be found anymore.
class ListItemChanged implements Exception {
  const ListItemChanged(this.path, this.item);

  final String path;
  final TaskItem item;

  @override
  String toString() => 'ListItemChanged: $item in $path';
}

/// The vault's lists, all in the `Tick/Lists` folder: the Inbox, where
/// quick capture goes, and named lists. Each is a markdown file of tasks.
class ListsRepository {
  /// [now] gives the time items are stamped with; tests pass a fixed one.
  ListsRepository(this._vault, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final VaultRepository _vault;
  final DateTime Function() _now;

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
  ///
  /// Waits for changes already queued, so it never shows a list from just
  /// before an edit was saved.
  Future<TaskList> read(String path) => _serialized(() => _read(path));

  /// [read] without waiting: for use inside the queue, which would
  /// otherwise wait on itself.
  Future<TaskList> _read(String path) async {
    if (!await _vault.exists(path)) return TaskList.empty();
    return TaskList.parse(await _vault.read(path));
  }

  /// Adds [text] to the bottom of the list at [path], creating the file if
  /// needed. Returns the updated list.
  Future<TaskList> addItem(String path, String text) async {
    if (text.trim().isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be empty');
    }
    return _update(path, (list) => list.addItem(text, now: _now()));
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
      return texts.fold(list, (list, text) => list.addItem(text, now: now));
    });
  }

  /// Checks or unchecks [item], which the caller saw at [index].
  ///
  /// If the file changed since and [index] holds something else, the first
  /// matching item is used instead; if there's none, throws
  /// [ListItemChanged].
  Future<TaskList> setDone(String path, int index, TaskItem item, bool done) =>
      _update(
        path,
        (list) =>
            list.setDone(_find(path, list, index, item), done, now: _now()),
      );

  /// Removes [item], which the caller saw at [index]. Found the same way as
  /// in [setDone].
  ///
  /// Returns the updated list and the line removed, exactly as written, for
  /// [insertLine] to put back.
  Future<({TaskList list, String line})> removeItem(
    String path,
    int index,
    TaskItem item,
  ) async {
    late String line;
    final list = await _update(path, (list) {
      final at = _find(path, list, index, item);
      line = list.lineOf(at);
      return list.removeItem(at);
    });
    return (list: list, line: line);
  }

  /// Puts back a [line] that [removeItem] took out, as item [index] (or at
  /// the bottom, if the list is now shorter), exactly as it was written:
  /// indent, bullet and fields included. Used to undo a delete.
  Future<TaskList> insertLine(String path, int index, String line) =>
      _update(path, (list) => list.insertLine(index, line));

  /// Changes [item]'s text, which the caller saw at [index]. Found the same
  /// way as in [setDone]. Throws [ArgumentError] if [text] is empty.
  Future<TaskList> editItem(
    String path,
    int index,
    TaskItem item,
    String text,
  ) async {
    if (text.trim().isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be empty');
    }
    return _update(
      path,
      (list) =>
          list.editItem(_find(path, list, index, item), text, now: _now()),
    );
  }

  /// Puts [item] back at [index] (or at the bottom, if the list is now
  /// shorter), creating the file if needed. Used to undo [removeItem].
  Future<TaskList> insertItem(String path, int index, TaskItem item) =>
      _update(path, (list) => list.insertItem(index, item));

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
        final updated = change(await _read(path));
        await _vault.write(path, updated.toMarkdown());
        return updated;
      });

  static int _find(String path, TaskList list, int index, TaskItem item) {
    final items = list.items;
    if (index >= 0 && index < items.length && items[index] == item) {
      return index;
    }
    final found = items.indexOf(item);
    if (found == -1) throw ListItemChanged(path, item);
    return found;
  }
}
