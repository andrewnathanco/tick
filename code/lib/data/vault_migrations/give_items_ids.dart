import 'package:tick/data/task_list_format.dart';
import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_repository.dart';

/// Version 4: every item gets an ID, written as an Obsidian block ID at
/// the end of its line (`- [ ] milk ^t3k9a2`), which Tick finds it by from
/// now on. Items that share an ID (a line copied in Obsidian) get new ones.
///
/// Only those lines change: an ID is added to the end, and nothing else on
/// the line or in the file moves. Lists already done are left alone, so
/// running it again after it was cut off carries on.
class GiveItemsIds extends VaultMigration {
  /// [newId] gives new IDs; tests pass a fixed one.
  const GiveItemsIds({this.newId = TaskList.randomId});

  final String Function() newId;

  static const _folder = 'Tick/Lists';

  @override
  int get to => 4;

  Future<List<String>> _lists(VaultRepository vault) async => [
    for (final path in await vault.list(_folder))
      if (path.toLowerCase().endsWith('.md')) path,
  ];

  @override
  Future<bool> needed(VaultRepository vault) async {
    for (final path in await _lists(vault)) {
      if (TaskList.parse(await vault.read(path)).needsIds) return true;
    }
    return false;
  }

  @override
  Future<String> describe(VaultRepository vault) async =>
      'Each item gets an ID at the end of its line (like ^t3k9a2), so Tick '
      'can always find it. Obsidian hides these while reading.';

  @override
  Future<void> run(VaultRepository vault) async {
    for (final path in await _lists(vault)) {
      final list = TaskList.parse(await vault.read(path));
      if (!list.needsIds) continue;
      await vault.write(path, list.withIds(newId).toMarkdown());
    }
  }
}
