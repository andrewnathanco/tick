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
    return ListCubit(ListsRepository(vault, now: testNow), 'Inbox.md');
  }

  test('starts loading', () {
    final cubit = inbox();
    expect(cubit.state.loading, isTrue);
    cubit.close();
  });

  blocTest<ListCubit, ListState>(
    'loads the list',
    build: () => inbox({'Inbox.md': '- [ ] milk\n'}),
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
    verify: (_) => expect(vault.files['Inbox.md'], '- [ ] milk$addedStamp\n'),
  );

  blocTest<ListCubit, ListState>(
    'checks off an item and saves it',
    build: () => inbox({'Inbox.md': '- [ ] milk\n'}),
    act: (cubit) async {
      await cubit.load();
      await cubit.setDone(0, const TaskItem('milk'), true);
    },
    expect: () => [
      hasItems(const [TaskItem('milk')]),
      hasItems([TaskItem('milk', done: true, updated: testTime)]),
    ],
    verify: (_) => expect(vault.files['Inbox.md'], '- [x] milk$updatedStamp\n'),
  );

  blocTest<ListCubit, ListState>(
    'removes an item',
    build: () => inbox({'Inbox.md': '- [ ] milk\n- [ ] eggs\n'}),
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
    build: () => inbox({'Inbox.md': '- [ ] milk\n'}),
    act: (cubit) async {
      await cubit.load();
      // edited on another device: milk is gone
      await vault.write('Inbox.md', '- [ ] bread\n');
      await cubit.setDone(0, const TaskItem('milk'), true);
    },
    expect: () => [
      hasItems(const [TaskItem('milk')]),
      hasItems(const [TaskItem('bread')]),
    ],
    verify: (_) => expect(vault.files['Inbox.md'], '- [ ] bread\n'),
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
    build: () => inbox({'Inbox.md': '- [ ] milk\n'}),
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
    build: () => inbox({'Inbox.md': '- [ ] milk\n- [ ] eggs\n'}),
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
    verify: (_) => expect(vault.files['Inbox.md'], '- [ ] milk\n- [ ] eggs\n'),
  );
}
