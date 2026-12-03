import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';

void main() {
  late InMemoryVaultRepository vault;
  late ListsRepository lists;

  void given(Map<String, String> files) {
    vault = InMemoryVaultRepository(files);
    lists = ListsRepository(vault);
  }

  setUp(() => given({}));

  test('names a list after its file', () {
    expect(
      ListRef.fromPath('Lists/Groceries.md'),
      const ListRef(path: 'Lists/Groceries.md', name: 'Groceries'),
    );
    expect(ListRef.fromPath('Inbox.md'), ListRef.inbox);
  });

  group('lists', () {
    test('always includes the Inbox, even before its file exists', () async {
      expect(await lists.lists(), const [
        ListRef(path: 'Inbox.md', name: 'Inbox'),
      ]);
    });

    test('lists markdown files in Lists after the Inbox, by name', () async {
      given({
        'Inbox.md': '',
        'Lists/work.md': '',
        'Lists/Groceries.md': '',
        'Lists/notes.txt': '',
        'Lists/Archive/Old.md': '',
        'Other.md': '',
      });
      expect((await lists.lists()).map((l) => l.name), [
        'Inbox',
        'Groceries',
        'work',
      ]);
    });

    test('marks only the Inbox as the Inbox', () async {
      given({'Lists/Inbox.md': ''});
      final all = await lists.lists();
      expect(all.map((l) => l.isInbox), [true, false]);
    });
  });

  group('read', () {
    test('reads a list file', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      expect((await lists.read('Inbox.md')).items, const [TaskItem('milk')]);
    });

    test('waits for edits already queued', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      final adding = lists.addItem('Inbox.md', 'eggs'); // not awaited
      final list = await lists.read('Inbox.md');
      await adding;

      expect(list.items, const [TaskItem('milk'), TaskItem('eggs')]);
    });

    test('treats a missing file as an empty list', () async {
      expect((await lists.read('Inbox.md')).items, isEmpty);
    });
  });

  group('addItem', () {
    test('creates the file for the first item', () async {
      await lists.addItem('Inbox.md', 'milk');
      expect(vault.files['Inbox.md'], '- [ ] milk\n');
    });

    test('adds to the bottom and returns the updated list', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      final updated = await lists.addItem('Inbox.md', 'eggs');
      expect(updated.items, const [TaskItem('milk'), TaskItem('eggs')]);
      expect(vault.files['Inbox.md'], '- [ ] milk\n- [ ] eggs\n');
    });

    test('keeps quick successive adds in order without losing any', () async {
      await Future.wait([
        for (var i = 0; i < 20; i++) lists.addItem('Inbox.md', 'item $i'),
      ]);
      expect((await lists.read('Inbox.md')).items, [
        for (var i = 0; i < 20; i++) TaskItem('item $i'),
      ]);
    });

    test('rejects empty text', () async {
      await expectLater(
        lists.addItem('Inbox.md', '  '),
        throwsA(isA<ArgumentError>()),
      );
      expect(vault.files, isEmpty);
    });
  });

  group('addItems', () {
    test('adds every item in order, in one save', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      final updated = await lists.addItems('Inbox.md', ['eggs', 'bread']);
      expect(updated.items, const [
        TaskItem('milk'),
        TaskItem('eggs'),
        TaskItem('bread'),
      ]);
      expect(vault.files['Inbox.md'], '- [ ] milk\n- [ ] eggs\n- [ ] bread\n');
    });

    test('adds none if any is empty', () async {
      await expectLater(
        lists.addItems('Inbox.md', ['eggs', ' ']),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        lists.addItems('Inbox.md', []),
        throwsA(isA<ArgumentError>()),
      );
      expect(vault.files, isEmpty);
    });
  });

  group('setDone', () {
    test('checks the item at the index', () async {
      given({'Inbox.md': '- [ ] milk\n- [ ] eggs\n'});
      await lists.setDone('Inbox.md', 1, const TaskItem('eggs'), true);
      expect(vault.files['Inbox.md'], '- [ ] milk\n- [x] eggs\n');
    });

    test('finds the item if the file changed and it moved', () async {
      given({'Inbox.md': '- [ ] new\n- [ ] milk\n- [ ] eggs\n'});
      // the caller saw eggs at index 1, before "new" was added elsewhere
      await lists.setDone('Inbox.md', 1, const TaskItem('eggs'), true);
      expect(vault.files['Inbox.md'], '- [ ] new\n- [ ] milk\n- [x] eggs\n');
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.setDone('Inbox.md', 0, const TaskItem('eggs'), true),
        throwsA(isA<ListItemChanged>()),
      );
      expect(vault.files['Inbox.md'], '- [ ] milk\n'); // unchanged
    });

    test('a failed change does not block later ones', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.setDone('Inbox.md', 0, const TaskItem('gone'), true),
        throwsA(isA<ListItemChanged>()),
      );
      await lists.addItem('Inbox.md', 'eggs');
      expect(vault.files['Inbox.md'], '- [ ] milk\n- [ ] eggs\n');
    });
  });

  group('removeItem', () {
    test('removes the item', () async {
      given({'Inbox.md': '- [ ] milk\n- [ ] eggs\n'});
      await lists.removeItem('Inbox.md', 0, const TaskItem('milk'));
      expect(vault.files['Inbox.md'], '- [ ] eggs\n');
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.removeItem('Inbox.md', 0, const TaskItem('eggs')),
        throwsA(isA<ListItemChanged>()),
      );
    });
  });

  group('editItem', () {
    test('changes the item text', () async {
      given({'Inbox.md': '- [ ] milk\n- [ ] eggs\n'});
      await lists.editItem('Inbox.md', 1, const TaskItem('eggs'), 'ten eggs');
      expect(vault.files['Inbox.md'], '- [ ] milk\n- [ ] ten eggs\n');
    });

    test('rejects empty text', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.editItem('Inbox.md', 0, const TaskItem('milk'), '  '),
        throwsArgumentError,
      );
      expect(vault.files['Inbox.md'], '- [ ] milk\n');
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.editItem('Inbox.md', 0, const TaskItem('eggs'), 'x'),
        throwsA(isA<ListItemChanged>()),
      );
    });
  });

  group('insertItem', () {
    test('undoes a remove', () async {
      given({'Inbox.md': '- [ ] milk\n- [x] eggs\n- [ ] bread\n'});
      const eggs = TaskItem('eggs', done: true);
      await lists.removeItem('Inbox.md', 1, eggs);
      await lists.insertItem('Inbox.md', 1, eggs);
      expect(vault.files['Inbox.md'], '- [ ] milk\n- [x] eggs\n- [ ] bread\n');
    });
  });

  group('createList', () {
    test('creates an empty file in Lists', () async {
      final ref = await lists.createList(' Groceries ');
      expect(ref, const ListRef(path: 'Lists/Groceries.md', name: 'Groceries'));
      expect(vault.files['Lists/Groceries.md'], '');
    });

    test('rejects a name that is already used, ignoring case', () async {
      given({'Lists/Groceries.md': ''});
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
    const groceries = ListRef(path: 'Lists/Groceries.md', name: 'Groceries');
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
    const groceries = ListRef(path: 'Lists/Groceries.md', name: 'Groceries');

    test('moves the contents to the new name', () async {
      given({'Lists/Groceries.md': '- [ ] milk\n'});
      final renamed = await lists.renameList(groceries, ' Shopping ');

      expect(
        renamed,
        const ListRef(path: 'Lists/Shopping.md', name: 'Shopping'),
      );
      expect(vault.files, {'Lists/Shopping.md': '- [ ] milk\n'});
    });

    test('can change only the case', () async {
      given({'Lists/Groceries.md': '- [ ] milk\n'});
      final renamed = await lists.renameList(groceries, 'groceries');

      expect(renamed.path, 'Lists/groceries.md');
      expect(vault.files, {'Lists/groceries.md': '- [ ] milk\n'});
    });

    test('rejects a taken name and keeps the list', () async {
      given({'Lists/Groceries.md': 'a', 'Lists/Work.md': 'b'});
      await expectLater(
        lists.renameList(groceries, 'work'),
        throwsArgumentError,
      );
      expect(vault.files, {'Lists/Groceries.md': 'a', 'Lists/Work.md': 'b'});
    });

    test('refuses the Inbox', () async {
      given({'Inbox.md': ''});
      await expectLater(
        lists.renameList(ListRef.inbox, 'Other'),
        throwsArgumentError,
      );
    });
  });

  group('deleteList', () {
    test('deletes the file', () async {
      given({'Inbox.md': '', 'Lists/Groceries.md': '- [ ] milk\n'});
      await lists.deleteList(ListRef.fromPath('Lists/Groceries.md'));
      expect(vault.files, {'Inbox.md': ''});
    });

    test('refuses the Inbox', () async {
      given({'Inbox.md': ''});
      await expectLater(lists.deleteList(ListRef.inbox), throwsArgumentError);
      expect(vault.files, {'Inbox.md': ''});
    });
  });
}
