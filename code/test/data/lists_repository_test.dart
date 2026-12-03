import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_store_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';

void main() {
  late InMemoryStoreRepository store;
  late ListsRepository lists;

  void given(Map<String, String> files) {
    store = InMemoryStoreRepository(files);
    lists = ListsRepository(store);
  }

  setUp(() => given({}));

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

    test('treats a missing file as an empty list', () async {
      expect((await lists.read('Inbox.md')).items, isEmpty);
    });
  });

  group('addItem', () {
    test('creates the file for the first item', () async {
      await lists.addItem('Inbox.md', 'milk');
      expect(store.files['Inbox.md'], '- [ ] milk\n');
    });

    test('adds to the bottom and returns the updated list', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      final updated = await lists.addItem('Inbox.md', 'eggs');
      expect(updated.items, const [TaskItem('milk'), TaskItem('eggs')]);
      expect(store.files['Inbox.md'], '- [ ] milk\n- [ ] eggs\n');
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
      expect(store.files, isEmpty);
    });
  });

  group('setDone', () {
    test('checks the item at the index', () async {
      given({'Inbox.md': '- [ ] milk\n- [ ] eggs\n'});
      await lists.setDone('Inbox.md', 1, const TaskItem('eggs'), true);
      expect(store.files['Inbox.md'], '- [ ] milk\n- [x] eggs\n');
    });

    test('finds the item if the file changed and it moved', () async {
      given({'Inbox.md': '- [ ] new\n- [ ] milk\n- [ ] eggs\n'});
      // the caller saw eggs at index 1, before "new" was added elsewhere
      await lists.setDone('Inbox.md', 1, const TaskItem('eggs'), true);
      expect(store.files['Inbox.md'], '- [ ] new\n- [ ] milk\n- [x] eggs\n');
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.setDone('Inbox.md', 0, const TaskItem('eggs'), true),
        throwsA(isA<ListItemChanged>()),
      );
      expect(store.files['Inbox.md'], '- [ ] milk\n'); // unchanged
    });

    test('a failed change does not block later ones', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.setDone('Inbox.md', 0, const TaskItem('gone'), true),
        throwsA(isA<ListItemChanged>()),
      );
      await lists.addItem('Inbox.md', 'eggs');
      expect(store.files['Inbox.md'], '- [ ] milk\n- [ ] eggs\n');
    });
  });

  group('removeItem', () {
    test('removes the item', () async {
      given({'Inbox.md': '- [ ] milk\n- [ ] eggs\n'});
      await lists.removeItem('Inbox.md', 0, const TaskItem('milk'));
      expect(store.files['Inbox.md'], '- [ ] eggs\n');
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Inbox.md': '- [ ] milk\n'});
      await expectLater(
        lists.removeItem('Inbox.md', 0, const TaskItem('eggs')),
        throwsA(isA<ListItemChanged>()),
      );
    });
  });

  group('createList', () {
    test('creates an empty file in Lists', () async {
      final ref = await lists.createList(' Groceries ');
      expect(ref, const ListRef(path: 'Lists/Groceries.md', name: 'Groceries'));
      expect(store.files['Lists/Groceries.md'], '');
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
}
