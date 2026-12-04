import 'package:tick/data/task_list_format.dart';
import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_repository.dart';

/// Version 3: "hide done items" was saved for each list in
/// `.tick/lists.json` (`"lists": {path: {"filter": {"done": "hide"}}}`);
/// it moves to each list's frontmatter as `tick-hide-done: true`, so it
/// goes with the file and shows in Obsidian.
///
/// It edits frontmatter with [TaskList.setProperty], which keeps every
/// other line of the file as it was.
class MoveHideDoneToFrontmatter extends VaultMigration {
  const MoveHideDoneToFrontmatter();

  static const _listsPath = '.tick/lists.json';
  static const _key = 'tick-hide-done';

  @override
  int get to => 3;

  /// Each list entry, by path, from `.tick/lists.json`.
  static Map<String, Map<String, Object?>> _entries(
    Map<String, Object?> json,
  ) => {
    if (json['lists'] case final Map<String, Object?> lists)
      for (final MapEntry(:key, :value) in lists.entries)
        if (value is Map<String, Object?>) key: value,
  };

  @override
  Future<bool> needed(VaultRepository vault) async =>
      _entries(await readTickJson(vault, _listsPath)).values
          .any((entry) => entry.containsKey('filter'));

  @override
  Future<String> describe(VaultRepository vault) async =>
      '"Hide done items" is saved in each list\'s own file.';

  @override
  Future<void> run(VaultRepository vault) async {
    final json = await readTickJson(vault, _listsPath);
    final entries = _entries(json);

    // the lists first: if this is cut off, running it again sets the same
    // property again
    for (final MapEntry(key: path, value: entry) in entries.entries) {
      final hides = switch (entry['filter']) {
        {'done': 'hide'} => true,
        _ => false,
      };
      if (!hides || !await vault.exists(path)) continue;
      final before = await vault.read(path);
      final after = TaskList.parse(before).setProperty(_key, 'true');
      if (after.toMarkdown() != before) {
        await vault.write(path, after.toMarkdown());
      }
    }

    final kept = <String, Object?>{
      for (final MapEntry(key: path, value: entry) in entries.entries)
        if (entry.keys.any((key) => key != 'filter'))
          path: {...entry}..remove('filter'),
    };
    if (kept.isEmpty) {
      json.remove('lists');
    } else {
      json['lists'] = kept;
    }
    await writeTickJson(vault, _listsPath, json);
  }
}
