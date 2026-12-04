import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';

import '../helpers/clock.dart';

void main() {
  late InMemoryVaultRepository vault;
  late ListsRepository lists;

  void given(Map<String, String> files) {
    vault = InMemoryVaultRepository(files);
    lists = ListsRepository(vault, now: testNow);
  }

  setUp(() => given({}));

  test('names a list after its file', () {
    expect(
      ListRef.fromPath('Tick/Lists/Groceries.md'),
      const ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries'),
    );
    expect(ListRef.fromPath('Tick/Lists/Inbox.md'), ListRef.inbox);
  });

  group('lists', () {
    test('always includes the Inbox, even before its file exists', () async {
      expect(await lists.lists(), const [
        ListRef(path: 'Tick/Lists/Inbox.md', name: 'Inbox'),
      ]);
    });

    test('lists markdown files in Lists after the Inbox, by name', () async {
      given({
        'Tick/Lists/Inbox.md': '',
        'Tick/Lists/work.md': '',
        'Tick/Lists/Groceries.md': '',
        'Tick/Lists/notes.txt': '',
        'Tick/Lists/Archive/Old.md': '',
        'Other.md': '',
      });
      expect((await lists.lists()).map((l) => l.name), [
        'Inbox',
        'Groceries',
        'work',
      ]);
    });

    test('lists the Inbox once, first, though it shares the folder', () async {
      given({'Tick/Lists/Groceries.md': '', 'Tick/Lists/Inbox.md': ''});
      final all = await lists.lists();
      expect(all.map((l) => l.name), ['Inbox', 'Groceries']);
      expect(all.map((l) => l.isInbox), [true, false]);
    });

    test('a list can\'t be called Inbox', () {
      expect(
        ListsRepository.nameProblem('inbox', existing: [ListRef.inbox]),
        isNotNull,
      );
    });
  });

  group('read', () {
    test('reads a list file', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      expect((await lists.read('Tick/Lists/Inbox.md')).items, const [
        TaskItem('milk'),
      ]);
    });

    test('waits for edits already queued', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      final adding = lists.addItem(
        'Tick/Lists/Inbox.md',
        'eggs',
      ); // not awaited
      final list = await lists.read('Tick/Lists/Inbox.md');
      await adding;

      expect(list.items, [const TaskItem('milk'), added('eggs')]);
    });

    test('treats a missing file as an empty list', () async {
      expect((await lists.read('Tick/Lists/Inbox.md')).items, isEmpty);
    });
  });

  group('addItem', () {
    test('creates the file for the first item', () async {
      await lists.addItem('Tick/Lists/Inbox.md', 'milk');
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk$addedStamp\n');
    });

    test('adds to the bottom and returns the updated list', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      final updated = await lists.addItem('Tick/Lists/Inbox.md', 'eggs');
      expect(updated.items, [const TaskItem('milk'), added('eggs')]);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk\n- [ ] eggs$addedStamp\n',
      );
    });

    test('keeps quick successive adds in order without losing any', () async {
      await Future.wait([
        for (var i = 0; i < 20; i++)
          lists.addItem('Tick/Lists/Inbox.md', 'item $i'),
      ]);
      expect((await lists.read('Tick/Lists/Inbox.md')).items, [
        for (var i = 0; i < 20; i++) added('item $i'),
      ]);
    });

    test('rejects empty text', () async {
      await expectLater(
        lists.addItem('Tick/Lists/Inbox.md', '  '),
        throwsA(isA<ArgumentError>()),
      );
      expect(vault.files, isEmpty);
    });
  });

  group('addItems', () {
    test('adds every item in order, in one save', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      final updated = await lists.addItems('Tick/Lists/Inbox.md', [
        'eggs',
        'bread',
      ]);
      expect(updated.items, [
        const TaskItem('milk'),
        added('eggs'),
        added('bread'),
      ]);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk\n- [ ] eggs$addedStamp\n- [ ] bread$addedStamp\n',
      );
    });

    test('adds none if any is empty', () async {
      await expectLater(
        lists.addItems('Tick/Lists/Inbox.md', ['eggs', ' ']),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        lists.addItems('Tick/Lists/Inbox.md', []),
        throwsA(isA<ArgumentError>()),
      );
      expect(vault.files, isEmpty);
    });
  });

  group('setDone', () {
    test('checks the item at the index', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n- [ ] eggs\n'});
      await lists.setDone(
        'Tick/Lists/Inbox.md',
        1,
        const TaskItem('eggs'),
        true,
      );
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk\n- [x] eggs$updatedStamp\n',
      );
    });

    test('finds the item if the file changed and it moved', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] new\n- [ ] milk\n- [ ] eggs\n'});
      // the caller saw eggs at index 1, before "new" was added elsewhere
      await lists.setDone(
        'Tick/Lists/Inbox.md',
        1,
        const TaskItem('eggs'),
        true,
      );
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] new\n- [ ] milk\n- [x] eggs$updatedStamp\n',
      );
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.setDone('Tick/Lists/Inbox.md', 0, const TaskItem('eggs'), true),
        throwsA(isA<ListItemChanged>()),
      );
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk\n'); // unchanged
    });

    test('a failed change does not block later ones', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.setDone('Tick/Lists/Inbox.md', 0, const TaskItem('gone'), true),
        throwsA(isA<ListItemChanged>()),
      );
      await lists.addItem('Tick/Lists/Inbox.md', 'eggs');
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk\n- [ ] eggs$addedStamp\n',
      );
    });
  });

  group('removeItem', () {
    test('removes the item', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n- [ ] eggs\n'});
      await lists.removeItem('Tick/Lists/Inbox.md', 0, const TaskItem('milk'));
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] eggs\n');
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.removeItem('Tick/Lists/Inbox.md', 0, const TaskItem('eggs')),
        throwsA(isA<ListItemChanged>()),
      );
    });
  });

  group('editItem', () {
    test('changes the item text', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n- [ ] eggs\n'});
      await lists.editItem(
        'Tick/Lists/Inbox.md',
        1,
        const TaskItem('eggs'),
        'ten eggs',
      );
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk\n- [ ] ten eggs$updatedStamp\n',
      );
    });

    test('rejects empty text', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.editItem('Tick/Lists/Inbox.md', 0, const TaskItem('milk'), '  '),
        throwsArgumentError,
      );
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk\n');
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.editItem('Tick/Lists/Inbox.md', 0, const TaskItem('eggs'), 'x'),
        throwsA(isA<ListItemChanged>()),
      );
    });
  });

  group('times', () {
    test('an edit keeps when the item was added', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk [added:: 2026-11-01T08:00]\n'});
      await lists.editItem(
        'Tick/Lists/Inbox.md',
        0,
        TaskItem('milk', added: DateTime(2026, 11, 1, 8)),
        'oat milk',
      );
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] oat milk [added:: 2026-11-01T08:00]$updatedStamp\n',
      );
    });

    test('checking off an item already done changes nothing', () async {
      given({'Tick/Lists/Inbox.md': '- [x] milk\n'});
      await lists.setDone(
        'Tick/Lists/Inbox.md',
        0,
        const TaskItem('milk', done: true),
        true,
      );
      expect(vault.files['Tick/Lists/Inbox.md'], '- [x] milk\n');
    });

    test('a later change replaces the updated time', () async {
      given({
        'Tick/Lists/Inbox.md': '- [x] milk [updated:: 2026-11-01T08:00]\n',
      });
      await lists.setDone(
        'Tick/Lists/Inbox.md',
        0,
        TaskItem('milk', done: true, updated: DateTime(2026, 11, 1, 8)),
        false,
      );
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk$updatedStamp\n');
    });
  });

  group('insertLine', () {
    test('undoes a remove exactly, indent and fields included', () async {
      const file =
          '- [ ] milk\n  * [x] eggs [added:: 2026-11-01T08:00] [due:: soon]\n- [ ] bread\n';
      given({'Tick/Lists/Inbox.md': file});
      final eggs = (await lists.read('Tick/Lists/Inbox.md')).items[1];
      final removed = await lists.removeItem('Tick/Lists/Inbox.md', 1, eggs);
      expect(removed.list.items.map((i) => i.text), ['milk', 'bread']);
      await lists.insertLine('Tick/Lists/Inbox.md', 1, removed.line);
      expect(vault.files['Tick/Lists/Inbox.md'], file);
    });
  });

  group('insertItem', () {
    test('undoes a remove', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk\n- [x] eggs\n- [ ] bread\n'});
      const eggs = TaskItem('eggs', done: true);
      await lists.removeItem('Tick/Lists/Inbox.md', 1, eggs);
      await lists.insertItem('Tick/Lists/Inbox.md', 1, eggs);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk\n- [x] eggs\n- [ ] bread\n',
      );
    });
  });

  group('createList', () {
    test('creates an empty file in Lists', () async {
      final ref = await lists.createList(' Groceries ');
      expect(
        ref,
        const ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries'),
      );
      expect(vault.files['Tick/Lists/Groceries.md'], '');
    });

    test('rejects a name that is already used, ignoring case', () async {
      given({'Tick/Lists/Groceries.md': ''});
      await expectLater(
        lists.createList('groceries'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects the name Inbox', () async {
      await expectLater(
        lists.createList('inbox'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('rejects empty, hidden and path-like names', () async {
      for (final name in ['', '  ', '.hidden', 'a/b', r'a\b']) {
        await expectLater(
          lists.createList(name),
          throwsA(isA<ArgumentError>()),
          reason: 'name "$name"',
        );
      }
    });
  });

  group('nameProblem', () {
    const groceries = ListRef(
      path: 'Tick/Lists/Groceries.md',
      name: 'Groceries',
    );
    final existing = [ListRef.inbox, groceries];

    test('allows a normal name, with spaces', () {
      expect(
        ListsRepository.nameProblem('Gift ideas', existing: existing),
        isNull,
      );
    });

    test('flags empty, hidden and path-like names', () {
      for (final name in ['', '  ', '.hidden', 'a/b', r'a\b']) {
        expect(ListsRepository.nameProblem(name), isNotNull, reason: name);
      }
    });

    test('flags a taken name, ignoring case, including the Inbox', () {
      expect(
        ListsRepository.nameProblem('groceries', existing: existing),
        isNotNull,
      );
      expect(
        ListsRepository.nameProblem('INBOX', existing: existing),
        isNotNull,
      );
    });

    test('lets a list keep its own name when renaming', () {
      expect(
        ListsRepository.nameProblem(
          'groceries',
          existing: existing,
          renaming: groceries,
        ),
        isNull,
      );
    });
  });

  group('renameList', () {
    const groceries = ListRef(
      path: 'Tick/Lists/Groceries.md',
      name: 'Groceries',
    );

    test('moves the contents to the new name', () async {
      given({'Tick/Lists/Groceries.md': '- [ ] milk\n'});
      final renamed = await lists.renameList(groceries, ' Shopping ');

      expect(
        renamed,
        const ListRef(path: 'Tick/Lists/Shopping.md', name: 'Shopping'),
      );
      expect(vault.files, {'Tick/Lists/Shopping.md': '- [ ] milk\n'});
    });

    test('can change only the case', () async {
      given({'Tick/Lists/Groceries.md': '- [ ] milk\n'});
      final renamed = await lists.renameList(groceries, 'groceries');

      expect(renamed.path, 'Tick/Lists/groceries.md');
      expect(vault.files, {'Tick/Lists/groceries.md': '- [ ] milk\n'});
    });

    test('rejects a taken name and keeps the list', () async {
      given({'Tick/Lists/Groceries.md': 'a', 'Tick/Lists/Work.md': 'b'});
      await expectLater(
        lists.renameList(groceries, 'work'),
        throwsArgumentError,
      );
      expect(vault.files, {
        'Tick/Lists/Groceries.md': 'a',
        'Tick/Lists/Work.md': 'b',
      });
    });

    test('refuses the Inbox', () async {
      given({'Tick/Lists/Inbox.md': ''});
      await expectLater(
        lists.renameList(ListRef.inbox, 'Other'),
        throwsArgumentError,
      );
    });
  });

  group('deleteList', () {
    test('deletes the file', () async {
      given({
        'Tick/Lists/Inbox.md': '',
        'Tick/Lists/Groceries.md': '- [ ] milk\n',
      });
      await lists.deleteList(ListRef.fromPath('Tick/Lists/Groceries.md'));
      expect(vault.files, {'Tick/Lists/Inbox.md': ''});
    });

    test('refuses the Inbox', () async {
      given({'Tick/Lists/Inbox.md': ''});
      await expectLater(lists.deleteList(ListRef.inbox), throwsArgumentError);
      expect(vault.files, {'Tick/Lists/Inbox.md': ''});
    });
  });
}
