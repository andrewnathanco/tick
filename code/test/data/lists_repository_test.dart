import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/models/list_options.dart';

import '../helpers/clock.dart';

const milk = TaskItem('milk', id: 'm');

void main() {
  late InMemoryVaultRepository vault;
  late ListsRepository lists;

  void given(Map<String, String> files) {
    vault = InMemoryVaultRepository(files);
    lists = ListsRepository(vault, now: testNow, newId: countingIds());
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
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      expect((await lists.read('Tick/Lists/Inbox.md')).items, const [milk]);
    });

    test('gives items without an ID one, and saves them', () async {
      given({'Tick/Lists/Inbox.md': '# Shop\n- [ ] milk ^m\n- [ ] eggs\n'});
      final list = await lists.read('Tick/Lists/Inbox.md');
      expect(list.items, const [milk, TaskItem('eggs', id: 'id1')]);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '# Shop\n- [ ] milk ^m\n- [ ] eggs ^id1\n',
      );
    });

    test('gives an item sharing an ID above it a new one', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n- [ ] milk ^m\n'});
      final list = await lists.read('Tick/Lists/Inbox.md');
      expect(list.items.map((item) => item.id), ['m', 'id1']);
    });

    test('doesn\'t save a list whose items all have IDs', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      final before = await vault.modified('Tick/Lists/Inbox.md');
      await lists.read('Tick/Lists/Inbox.md');
      expect(await vault.modified('Tick/Lists/Inbox.md'), before);
    });

    test('waits for edits already queued', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      final adding = lists.addItem(
        'Tick/Lists/Inbox.md',
        'eggs',
      ); // not awaited
      final list = await lists.read('Tick/Lists/Inbox.md');
      await adding;

      expect(list.items, [milk, added('eggs', 'id1')]);
    });

    test('treats a missing file as an empty list', () async {
      expect((await lists.read('Tick/Lists/Inbox.md')).items, isEmpty);
      expect(vault.files, isEmpty);
    });
  });

  group('addItem', () {
    test('creates the file for the first item', () async {
      await lists.addItem('Tick/Lists/Inbox.md', 'milk');
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk$addedStamp ^id1\n',
      );
    });

    test('adds to the bottom and returns the updated list', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      final updated = await lists.addItem('Tick/Lists/Inbox.md', 'eggs');
      expect(updated.items, [milk, added('eggs', 'id1')]);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk ^m\n- [ ] eggs$addedStamp ^id1\n',
      );
    });

    test('passes over an ID already in the list', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^id1\n'});
      final updated = await lists.addItem('Tick/Lists/Inbox.md', 'eggs');
      expect(updated.items.last.id, 'id2');
    });

    test('keeps quick successive adds in order without losing any', () async {
      await Future.wait([
        for (var i = 0; i < 20; i++)
          lists.addItem('Tick/Lists/Inbox.md', 'item $i'),
      ]);
      expect((await lists.read('Tick/Lists/Inbox.md')).items, [
        for (var i = 0; i < 20; i++) added('item $i', 'id${i + 1}'),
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
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      final updated = await lists.addItems('Tick/Lists/Inbox.md', [
        'eggs',
        'bread',
      ]);
      expect(updated.items, [
        milk,
        added('eggs', 'id1'),
        added('bread', 'id2'),
      ]);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk ^m\n'
        '- [ ] eggs$addedStamp ^id1\n'
        '- [ ] bread$addedStamp ^id2\n',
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
    test('checks the item with the ID', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n- [ ] eggs ^e\n'});
      await lists.setDone('Tick/Lists/Inbox.md', 'e', true);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk ^m\n- [x] eggs$updatedStamp ^e\n',
      );
    });

    test('finds it wherever it moved to', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] eggs ^e\n- [ ] milk ^m\n'});
      await lists.setDone('Tick/Lists/Inbox.md', 'e', true);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [x] eggs$updatedStamp ^e\n- [ ] milk ^m\n',
      );
    });

    test('tells apart items with the same text', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^a\n- [ ] milk ^b\n'});
      await lists.setDone('Tick/Lists/Inbox.md', 'b', true);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk ^a\n- [x] milk$updatedStamp ^b\n',
      );
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      await expectLater(
        lists.setDone('Tick/Lists/Inbox.md', 'e', true),
        throwsA(isA<ListItemChanged>()),
      );
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk ^m\n');
    });

    test('a failed change does not block later ones', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      await expectLater(
        lists.setDone('Tick/Lists/Inbox.md', 'gone', true),
        throwsA(isA<ListItemChanged>()),
      );
      await lists.addItem('Tick/Lists/Inbox.md', 'eggs');
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk ^m\n- [ ] eggs$addedStamp ^id1\n',
      );
    });
  });

  group('removeItem', () {
    test('removes the item, saying where it was', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n- [ ] eggs ^e\n'});
      final removed = await lists.removeItem('Tick/Lists/Inbox.md', 'e');
      expect(removed.index, 1);
      expect(removed.line, '- [ ] eggs ^e');
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk ^m\n');
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      await expectLater(
        lists.removeItem('Tick/Lists/Inbox.md', 'e'),
        throwsA(isA<ListItemChanged>()),
      );
    });
  });

  group('editItem', () {
    test('changes the item text, keeping its ID', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n- [ ] eggs ^e\n'});
      await lists.editItem('Tick/Lists/Inbox.md', 'e', 'ten eggs');
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk ^m\n- [ ] ten eggs$updatedStamp ^e\n',
      );
    });

    test('rejects empty text', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      await expectLater(
        lists.editItem('Tick/Lists/Inbox.md', 'm', '  '),
        throwsArgumentError,
      );
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk ^m\n');
    });

    test('throws ListItemChanged if the item is gone', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      await expectLater(
        lists.editItem('Tick/Lists/Inbox.md', 'e', 'x'),
        throwsA(isA<ListItemChanged>()),
      );
    });
  });

  group('times', () {
    test('an edit keeps when the item was added', () async {
      given({
        'Tick/Lists/Inbox.md': '- [ ] milk [added:: 2026-11-01T08:00] ^m\n',
      });
      await lists.editItem('Tick/Lists/Inbox.md', 'm', 'oat milk');
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] oat milk [added:: 2026-11-01T08:00]$updatedStamp ^m\n',
      );
    });

    test('checking off an item already done changes nothing', () async {
      given({'Tick/Lists/Inbox.md': '- [x] milk ^m\n'});
      await lists.setDone('Tick/Lists/Inbox.md', 'm', true);
      expect(vault.files['Tick/Lists/Inbox.md'], '- [x] milk ^m\n');
    });

    test('a later change replaces the updated time', () async {
      given({
        'Tick/Lists/Inbox.md': '- [x] milk [updated:: 2026-11-01T08:00] ^m\n',
      });
      await lists.setDone('Tick/Lists/Inbox.md', 'm', false);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk$updatedStamp ^m\n',
      );
    });
  });

  group('insertLine', () {
    test('undoes a remove exactly, indent and fields included', () async {
      const file =
          '- [ ] milk ^m\n'
          '  * [x] eggs [added:: 2026-11-01T08:00] [due:: soon] ^e\n'
          '- [ ] bread ^b\n';
      given({'Tick/Lists/Inbox.md': file});
      final removed = await lists.removeItem('Tick/Lists/Inbox.md', 'e');
      expect(removed.list.items.map((i) => i.text), ['milk', 'bread']);
      await lists.insertLine(
        'Tick/Lists/Inbox.md',
        removed.index,
        removed.line,
      );
      expect(vault.files['Tick/Lists/Inbox.md'], file);
    });

    test('a line put back with an ID used since gets a new one', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      await lists.insertLine('Tick/Lists/Inbox.md', 1, '- [ ] other ^m');
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '- [ ] milk ^m\n- [ ] other ^id1\n',
      );
    });
  });

  group('icons', () {
    test('sets an icon in the frontmatter, and takes it out', () async {
      given({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      await lists.setIcon('Tick/Lists/Inbox.md', const EmojiSymbol('🛒'));
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '---\ntick-icon: "🛒"\n---\n- [ ] milk ^m\n',
      );
      expect(
        (await lists.optionsOf('Tick/Lists/Inbox.md')).icon,
        const EmojiSymbol('🛒'),
      );

      await lists.setIcon('Tick/Lists/Inbox.md', const IconSymbol('cart'));
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '---\ntick-icon: cart\n---\n- [ ] milk ^m\n',
      );

      await lists.setIcon('Tick/Lists/Inbox.md', null);
      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk ^m\n');
    });

    test('reading options doesn\'t give items IDs', () async {
      given({'Tick/Lists/Inbox.md': '---\ntick-icon: cart\n---\n- [ ] milk\n'});
      expect(
        (await lists.optionsOf('Tick/Lists/Inbox.md')).icon,
        const IconSymbol('cart'),
      );
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '---\ntick-icon: cart\n---\n- [ ] milk\n',
      );
    });

    test('a missing list has the default options', () async {
      expect(await lists.optionsOf('Tick/Lists/Gone.md'), const ListOptions());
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
