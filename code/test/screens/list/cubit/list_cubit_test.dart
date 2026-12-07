import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';

import '../../../helpers/clock.dart';

const milk = TaskItem('milk', id: 'm');
const eggs = TaskItem('eggs', id: 'e');
const bread = TaskItem('bread', id: 'b');

Matcher hasItems(List<TaskItem> items) => isA<ListState>()
    .having((s) => s.list?.items, 'items', items)
    .having((s) => s.error, 'error', isNull);

void main() {
  late InMemoryVaultRepository vault;

  ListCubit inbox([Map<String, String> files = const {}]) {
    vault = InMemoryVaultRepository(files);
    return ListCubit(
      ListsRepository(vault, now: testNow, newId: countingIds()),
      'Tick/Lists/Inbox.md',
    );
  }

  test('starts loading', () {
    final cubit = inbox();
    expect(cubit.state.loading, isTrue);
    cubit.close();
  });

  blocTest<ListCubit, ListState>(
    'loads the list',
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'}),
    act: (cubit) => cubit.load(),
    expect: () => [
      hasItems(const [milk]),
    ],
  );

  blocTest<ListCubit, ListState>(
    'loads a missing file as an empty list',
    build: inbox,
    act: (cubit) => cubit.load(),
    expect: () => [hasItems(const [])],
  );

  blocTest<ListCubit, ListState>(
    'adds an item and saves it',
    build: inbox,
    act: (cubit) async {
      await cubit.load();
      await cubit.add('milk');
    },
    expect: () => [
      hasItems(const []),
      hasItems([TaskItem('milk', added: testTime, id: 'id1')]),
    ],
    verify: (_) => expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [ ] milk$addedStamp ^id1\n',
    ),
  );

  blocTest<ListCubit, ListState>(
    'checks off an item and saves it',
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'}),
    act: (cubit) async {
      await cubit.load();
      await cubit.setDone(milk, true);
    },
    expect: () => [
      hasItems(const [milk]),
      hasItems([TaskItem('milk', done: true, updated: testTime, id: 'm')]),
    ],
    verify: (_) => expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [x] milk$updatedStamp ^m\n',
    ),
  );

  blocTest<ListCubit, ListState>(
    'removes an item',
    build: () =>
        inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n- [ ] eggs ^e\n'}),
    act: (cubit) async {
      await cubit.load();
      await cubit.remove(milk);
    },
    expect: () => [
      hasItems(const [milk, eggs]),
      hasItems(const [eggs]),
    ],
  );

  blocTest<ListCubit, ListState>(
    'reloads when the item changed elsewhere',
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'}),
    act: (cubit) async {
      await cubit.load();
      // edited on another device: milk is gone
      await vault.write('Tick/Lists/Inbox.md', '- [ ] bread ^b\n');
      await cubit.setDone(milk, true);
    },
    expect: () => [
      hasItems(const [milk]),
      hasItems(const [bread]),
    ],
    verify: (_) =>
        expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] bread ^b\n'),
  );

  blocTest<ListCubit, ListState>(
    'keeps the list and reports the error when a change fails',
    build: inbox,
    act: (cubit) async {
      await cubit.load();
      await cubit.add('   '); // empty text is rejected
    },
    expect: () => [
      hasItems(const []),
      isA<ListState>()
          .having((s) => s.list?.items, 'items', isEmpty)
          .having((s) => s.error, 'error', isA<ArgumentError>()),
    ],
  );

  blocTest<ListCubit, ListState>(
    'edits an item',
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'}),
    act: (cubit) async {
      await cubit.load();
      await cubit.edit(milk, 'oat milk');
    },
    expect: () => [
      hasItems(const [milk]),
      hasItems([TaskItem('oat milk', updated: testTime, id: 'm')]),
    ],
  );

  blocTest<ListCubit, ListState>(
    'restores a removed item where it was',
    build: () =>
        inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n- [ ] eggs ^e\n'}),
    act: (cubit) async {
      await cubit.load();
      final removed = await cubit.remove(milk);
      await cubit.restore(removed!.index, removed.line);
    },
    expect: () => [
      hasItems(const [milk, eggs]),
      hasItems(const [eggs]),
      hasItems(const [milk, eggs]),
    ],
    verify: (_) => expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [ ] milk ^m\n- [ ] eggs ^e\n',
    ),
  );
  group('ticked here', () {
    test('remembers items ticked off, through reloads', () async {
      final cubit = inbox({
        'Tick/Lists/Inbox.md': '- [ ] milk ^m\n- [x] eggs ^e\n',
      });
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.setDone(milk, true);
      await cubit.load(); // as after the file check sees Tick's own save

      final [ticked, doneBefore] = cubit.state.list!.items;
      expect(cubit.state.wasTickedHere(ticked), isTrue);
      expect(cubit.state.wasTickedHere(doneBefore), isFalse);
    });

    test('forgets an item ticked back on', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.setDone(milk, true);
      await cubit.setDone(cubit.state.list!.items.first, false);

      expect(cubit.state.tickedHere, isEmpty);
    });

    test('follows an item ticked here when it\'s edited', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.setDone(milk, true);
      await cubit.edit(cubit.state.list!.items.first, 'oat milk');

      final [item] = cubit.state.list!.items;
      expect(item.text, 'oat milk');
      expect(cubit.state.wasTickedHere(item), isTrue);
    });

    test('an item put back after removing is still ticked here', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.setDone(milk, true);
      final removed = await cubit.remove(cubit.state.list!.items.first);
      await cubit.restore(removed!.index, removed.line);

      expect(cubit.state.wasTickedHere(cubit.state.list!.items.first), isTrue);
    });

    test('a failed tick isn\'t remembered', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      addTearDown(cubit.close);
      await cubit.load();
      await vault.write('Tick/Lists/Inbox.md', '- [ ] bread ^b\n');
      await cubit.setDone(milk, true);

      expect(cubit.state.tickedHere, isEmpty);
    });
  });
  group('watching', () {
    const every = Duration(milliseconds: 10);
    Future<void> wait() => Future<void>.delayed(every * 4);

    test('reloads when the file changes elsewhere', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      addTearDown(cubit.close);
      await cubit.load();
      cubit.startWatching(every);
      await wait(); // notes the time
      await vault.write('Tick/Lists/Inbox.md', '- [ ] bread ^b\n');
      await wait();

      expect(cubit.state.list?.items, const [bread]);
    });

    test('stops when asked', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
      addTearDown(cubit.close);
      await cubit.load();
      cubit.startWatching(every);
      await wait();
      cubit.stopWatching();
      await vault.write('Tick/Lists/Inbox.md', '- [ ] bread ^b\n');
      await wait();

      expect(cubit.state.list?.items, const [milk]);
    });

    test('a list deleted elsewhere is gone, as it\'s noticed', () async {
      vault = InMemoryVaultRepository({'Tick/Lists/Work.md': ''});
      final cubit = ListCubit(ListsRepository(vault), 'Tick/Lists/Work.md');
      addTearDown(cubit.close);
      await cubit.load();
      cubit.startWatching(every);
      await wait();
      await vault.delete('Tick/Lists/Work.md');
      await wait();

      expect(cubit.state.gone, isTrue);
    });

    test('a list deleted elsewhere is gone', () async {
      final cubit = ListCubit(
        ListsRepository(
          vault = InMemoryVaultRepository({'Tick/Lists/Work.md': ''}),
        ),
        'Tick/Lists/Work.md',
      );
      addTearDown(cubit.close);
      await cubit.load();
      await vault.delete('Tick/Lists/Work.md');
      await cubit.refresh();
      expect(cubit.state.gone, isTrue);
    });

    test('the Inbox is never gone', () async {
      final cubit = inbox();
      addTearDown(cubit.close);
      await cubit.refresh();
      expect(cubit.state.gone, isFalse);
    });
  });
}
