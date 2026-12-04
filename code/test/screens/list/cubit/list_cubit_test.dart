import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';

import '../../../helpers/clock.dart';

Matcher hasItems(List<TaskItem> items) => isA<ListState>()
    .having((s) => s.list?.items, 'items', items)
    .having((s) => s.error, 'error', isNull);

void main() {
  late InMemoryVaultRepository vault;

  ListCubit inbox([Map<String, String> files = const {}]) {
    vault = InMemoryVaultRepository(files);
    return ListCubit(
      ListsRepository(vault, now: testNow),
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
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'}),
    act: (cubit) => cubit.load(),
    expect: () => [
      hasItems(const [TaskItem('milk')]),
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
      hasItems([added('milk')]),
    ],
    verify: (_) =>
        expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk$addedStamp\n'),
  );

  blocTest<ListCubit, ListState>(
    'checks off an item and saves it',
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'}),
    act: (cubit) async {
      await cubit.load();
      await cubit.setDone(0, const TaskItem('milk'), true);
    },
    expect: () => [
      hasItems(const [TaskItem('milk')]),
      hasItems([TaskItem('milk', done: true, updated: testTime)]),
    ],
    verify: (_) =>
        expect(vault.files['Tick/Lists/Inbox.md'], '- [x] milk$updatedStamp\n'),
  );

  blocTest<ListCubit, ListState>(
    'removes an item',
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n- [ ] eggs\n'}),
    act: (cubit) async {
      await cubit.load();
      await cubit.remove(0, const TaskItem('milk'));
    },
    expect: () => [
      hasItems(const [TaskItem('milk'), TaskItem('eggs')]),
      hasItems(const [TaskItem('eggs')]),
    ],
  );

  blocTest<ListCubit, ListState>(
    'reloads when the item changed elsewhere',
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'}),
    act: (cubit) async {
      await cubit.load();
      // edited on another device: milk is gone
      await vault.write('Tick/Lists/Inbox.md', '- [ ] bread\n');
      await cubit.setDone(0, const TaskItem('milk'), true);
    },
    expect: () => [
      hasItems(const [TaskItem('milk')]),
      hasItems(const [TaskItem('bread')]),
    ],
    verify: (_) => expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] bread\n'),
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
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'}),
    act: (cubit) async {
      await cubit.load();
      await cubit.edit(0, const TaskItem('milk'), 'oat milk');
    },
    expect: () => [
      hasItems(const [TaskItem('milk')]),
      hasItems([TaskItem('oat milk', updated: testTime)]),
    ],
  );

  blocTest<ListCubit, ListState>(
    'restores a removed item where it was',
    build: () => inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n- [ ] eggs\n'}),
    act: (cubit) async {
      await cubit.load();
      final line = await cubit.remove(0, const TaskItem('milk'));
      await cubit.restore(0, line!);
    },
    expect: () => [
      hasItems(const [TaskItem('milk'), TaskItem('eggs')]),
      hasItems(const [TaskItem('eggs')]),
      hasItems(const [TaskItem('milk'), TaskItem('eggs')]),
    ],
    verify: (_) =>
        expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk\n- [ ] eggs\n'),
  );
  group('ticked here', () {
    test('remembers items ticked off, through reloads', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n- [x] eggs\n'});
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.setDone(0, const TaskItem('milk'), true);
      await cubit.load(); // as after the file check sees Tick's own save

      final [milk, eggs] = cubit.state.list!.items;
      expect(cubit.state.wasTickedHere(milk), isTrue);
      expect(cubit.state.wasTickedHere(eggs), isFalse); // done before
    });

    test('forgets an item ticked back on', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.setDone(0, const TaskItem('milk'), true);
      await cubit.setDone(0, cubit.state.list!.items.first, false);

      expect(cubit.state.tickedHere, isEmpty);
    });

    test('follows an item ticked here when it\'s edited', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.setDone(0, const TaskItem('milk'), true);
      await cubit.edit(0, cubit.state.list!.items.first, 'oat milk');

      final [item] = cubit.state.list!.items;
      expect(item.text, 'oat milk');
      expect(cubit.state.wasTickedHere(item), isTrue);
    });

    test('an item put back after removing is still ticked here', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.setDone(0, const TaskItem('milk'), true);
      final line = await cubit.remove(0, cubit.state.list!.items.first);
      await cubit.restore(0, line!);

      expect(cubit.state.wasTickedHere(cubit.state.list!.items.first), isTrue);
    });

    test('a failed tick isn\'t remembered', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      addTearDown(cubit.close);
      await cubit.load();
      await vault.write('Tick/Lists/Inbox.md', '- [ ] bread\n');
      await cubit.setDone(0, const TaskItem('milk'), true);

      expect(cubit.state.tickedHere, isEmpty);
    });
  });
  group('watching', () {
    const every = Duration(milliseconds: 10);
    Future<void> wait() => Future<void>.delayed(every * 4);

    test('reloads when the file changes elsewhere', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      addTearDown(cubit.close);
      await cubit.load();
      cubit.startWatching(every);
      await wait(); // notes the time
      await vault.write('Tick/Lists/Inbox.md', '- [ ] bread\n');
      await wait();

      expect(cubit.state.list?.items, const [TaskItem('bread')]);
    });

    test('stops when asked', () async {
      final cubit = inbox({'Tick/Lists/Inbox.md': '- [ ] milk\n'});
      addTearDown(cubit.close);
      await cubit.load();
      cubit.startWatching(every);
      await wait();
      cubit.stopWatching();
      await vault.write('Tick/Lists/Inbox.md', '- [ ] bread\n');
      await wait();

      expect(cubit.state.list?.items, const [TaskItem('milk')]);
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
