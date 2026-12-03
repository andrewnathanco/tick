import 'package:tick/data/vault_repository.dart';
import 'package:tick/data/task_list_format.dart';

/// A list in the vault: its file and display name.
class ListRef {
  const ListRef({required this.path, required this.name});

  /// The list at [path], named after its file.
  ListRef.fromPath(this.path) : name = _nameOf(path);

  static const inbox = ListRef(path: ListsRepository.inboxPath, name: 'Inbox');

  static String _nameOf(String path) {
    final file = path.split('/').last;
    return file.toLowerCase().endsWith('.md')
        ? file.substring(0, file.length - '.md'.length)
        : file;
  }

  /// e.g. `Inbox.md` or `Lists/Groceries.md`.
  final String path;

  /// The file name without `.md`, e.g. `Groceries`.
  final String name;

  bool get isInbox => path == ListsRepository.inboxPath;

  @override
  bool operator ==(Object other) =>
      other is ListRef && other.path == path && other.name == name;

  @override
  int get hashCode => Object.hash(path, name);

  @override
  String toString() => 'ListRef($path)';
}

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

/// The vault's lists: the Inbox, where quick capture goes, and named lists
/// in the `Lists` folder. Each is a markdown file of tasks.
class ListsRepository {
  ListsRepository(this._vault);

  final VaultRepository _vault;

  static const inboxPath = 'Inbox.md';
  static const listsFolder = 'Lists';

  /// Changes are queued so quick successive edits (two items captured in a
  /// row) never read the same file and overwrite each other.
  Future<void> _queue = Future.value();

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// The Inbox first (even before its file exists), then every list in the
  /// `Lists` folder, sorted by name ignoring case.
  Future<List<ListRef>> lists() async {
    final named = [
      for (final path in await _vault.list(listsFolder))
        if (path.toLowerCase().endsWith('.md')) ListRef.fromPath(path),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return [ListRef.inbox, ...named];
  }

  /// Whether there's a list at [path]. The Inbox always counts, even before
  /// its file exists.
  Future<bool> hasList(String path) async =>
      path == inboxPath || await _vault.exists(path);

  /// The list at [path], or an empty list if its file doesn't exist yet.
  Future<TaskList> read(String path) async {
    if (!await _vault.exists(path)) return TaskList.empty();
    return TaskList.parse(await _vault.read(path));
  }

  /// Adds [text] to the bottom of the list at [path], creating the file if
  /// needed. Returns the updated list.
  Future<TaskList> addItem(String path, String text) async {
    if (text.trim().isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be empty');
    }
    return _update(path, (list) => list.addItem(text));
  }

  /// Adds each of [texts] to the bottom of the list at [path], in order, in
  /// a single save. Throws [ArgumentError] if there are none or any is
  /// empty, without adding any.
  Future<TaskList> addItems(String path, List<String> texts) async {
    if (texts.isEmpty || texts.any((text) => text.trim().isEmpty)) {
      throw ArgumentError.value(texts, 'texts', 'must all have text');
    }
    return _update(
      path,
      (list) => texts.fold(list, (list, text) => list.addItem(text)),
    );
  }

  /// Checks or unchecks [item], which the caller saw at [index].
  ///
  /// If the file changed since and [index] holds something else, the first
  /// matching item is used instead; if there's none, throws
  /// [ListItemChanged].
  Future<TaskList> setDone(String path, int index, TaskItem item, bool done) =>
      _update(
        path,
        (list) => list.setDone(_find(path, list, index, item), done),
      );

  /// Removes [item], which the caller saw at [index]. Found the same way as
  /// in [setDone].
  Future<TaskList> removeItem(String path, int index, TaskItem item) =>
      _update(path, (list) => list.removeItem(_find(path, list, index, item)));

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
      (list) => list.editItem(_find(path, list, index, item), text),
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

  /// Creates an empty list called [name] in the `Lists` folder.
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
        final updated = change(await read(path));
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
