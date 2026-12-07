import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_migrations/give_items_ids.dart';
import 'package:tick/data/vault_migrations/move_hide_done_to_frontmatter.dart';
import 'package:tick/data/vault_migrations/move_lists_into_tick_folder.dart';
import 'package:tick/data/vault_migrations/split_tick_settings.dart';
import 'package:tick/data/vault_repository.dart';

/// A step that records running, can fail the first [failures] times, and
/// has something to do unless [idle].
class _Step extends VaultMigration {
  _Step(this.to, {this.failures = 0, this.idle = false});

  @override
  final int to;
  int failures;
  final bool idle;
  int runs = 0;

  @override
  Future<bool> needed(VaultRepository vault) async => !idle;

  @override
  Future<String> describe(VaultRepository vault) async => 'Step $to';

  @override
  Future<void> run(VaultRepository vault) async {
    runs++;
    if (failures > 0) {
      failures--;
      throw StateError('cut off');
    }
  }
}

void main() {
  const path = VaultLayout.path;

  late InMemoryVaultRepository vault;

  VaultLayout given(Map<String, String> files, List<VaultMigration> steps) {
    vault = InMemoryVaultRepository(files);
    return VaultLayout(vault, migrations: steps);
  }

  test('this Tick is on version 4', () {
    expect(VaultLayout(InMemoryVaultRepository()).current, 4);
  });

  group('version', () {
    test('is 0 for a vault from before versions', () async {
      expect(await given({'Inbox.md': ''}, []).version(), 0);
    });

    test('is 0 when the settings file is broken', () async {
      expect(await given({path: '{not json'}, []).version(), 0);
    });

    test('reads the saved version', () async {
      expect(await given({path: '{"version": 1}'}, []).version(), 1);
    });
  });

  group('check', () {
    test('a vault on this version is up to date', () async {
      final layout = given({path: '{"version": 2}'}, [_Step(1), _Step(2)]);
      expect(await layout.check(), VaultLayoutStatus.upToDate);
    });

    test('a vault with steps to run is out of date', () async {
      final layout = given({path: '{"version": 1}'}, [_Step(1), _Step(2)]);
      expect(await layout.check(), VaultLayoutStatus.outOfDate);
      expect(await layout.version(), 1); // not changed until agreed
      expect(await layout.changes(), ['Step 2']);
    });

    test('an old vault with nothing to change is stamped, not asked', () async {
      final layout = given({}, [_Step(1, idle: true), _Step(2, idle: true)]);
      expect(await layout.check(), VaultLayoutStatus.upToDate);
      expect(vault.files[path], '{\n  "version": 2\n}\n');
    });

    test('lists only the steps with something to do', () async {
      final layout = given({}, [_Step(1, idle: true), _Step(2)]);
      expect(await layout.changes(), ['Step 2']);
    });

    test('a vault from a newer Tick is too new', () async {
      final layout = given({path: '{"version": 3}'}, [_Step(1), _Step(2)]);
      expect(await layout.check(), VaultLayoutStatus.tooNew);
      await expectLater(layout.upgrade(), throwsStateError);
    });
  });

  group('upgrade', () {
    test('runs each step it hasn\'t had, saving the version', () async {
      final steps = [_Step(1), _Step(2), _Step(3)];
      final layout = given({path: '{"version": 1}'}, steps);

      await layout.upgrade();

      expect([for (final step in steps) step.runs], [0, 1, 1]);
      expect(await layout.version(), 3);
    });

    test('carries on from where it was cut off', () async {
      final steps = [_Step(1), _Step(2, failures: 1)];
      final layout = given({}, steps);

      await expectLater(layout.upgrade(), throwsStateError);
      expect(await layout.version(), 1);

      await layout.upgrade();
      expect([for (final step in steps) step.runs], [1, 2]);
      expect(await layout.version(), 2);
    });

    test('keeps other keys in the settings file', () async {
      final layout = given({path: '{"theme": "dark"}'}, [_Step(1)]);
      await layout.upgrade();
      expect(vault.files[path], contains('"theme": "dark"'));
    });
  });

  group('every step, from a vault before versions', () {
    test('ends with everything where this Tick keeps it', () async {
      vault = InMemoryVaultRepository({
        'Inbox.md': '- [ ] milk\n',
        'Lists/Groceries.md': '- [ ] eggs\n',
        path:
            '{"defaultList": "Lists/Groceries.md", '
            '"lists": {"Lists/Groceries.md": {"filter": {"done": "hide"}}}}',
        '.tick/commands.json':
            '{"commands": [{"id": "a", "name": "A", "chain": [1], '
            '"emoji": "⭐", "action": {"type": "addToList", '
            '"list": "Inbox.md"}}]}',
      });
      var count = 0;
      final layout = VaultLayout(
        vault,
        migrations: [
          const SplitTickSettings(),
          const MoveListsIntoTickFolder(),
          const MoveHideDoneToFrontmatter(),
          GiveItemsIds(newId: () => 'id${++count}'),
        ],
      );
      expect(layout.migrations.length, VaultLayout.defaultMigrations.length);
      expect(await layout.check(), VaultLayoutStatus.outOfDate);

      await layout.upgrade();

      expect(vault.files.keys.toSet(), {
        'Tick/Lists/Inbox.md',
        'Tick/Lists/Groceries.md',
        path,
        '.tick/lists.json',
        '.tick/commands.json',
      });
      expect(vault.files[path], '{\n  "version": 4\n}\n');
      expect(
        vault.files['Tick/Lists/Groceries.md'],
        '---\ntick-hide-done: true\n---\n- [ ] eggs ^id1\n',
      );
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk ^id2\n');
      expect(vault.files['.tick/lists.json'], isNot(contains('"lists"')));
      expect(
        vault.files['.tick/lists.json'],
        contains('"defaultList": "Tick/Lists/Groceries.md"'),
      );
      expect(
        vault.files['.tick/commands.json'],
        contains('"list": "Tick/Lists/Inbox.md"'),
      );
      expect(await layout.check(), VaultLayoutStatus.upToDate);
    });
  });
}
