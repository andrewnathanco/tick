import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/list_picker/cubit/lists_cubit.dart';

void main() {
  const inbox = ListRef(path: 'Tick/Lists/Inbox.md', name: 'Inbox');
  const groceries = ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries');

  late InMemoryVaultRepository vault;

  ListsCubit cubit([Map<String, String> files = const {}]) {
    vault = InMemoryVaultRepository(files);
    return ListsCubit(ListsRepository(vault));
  }

  test('starts loading', () {
    final lists = cubit();
    expect(lists.state, isNull);
    lists.close();
  });

  blocTest<ListsCubit, List<ListRef>?>(
    'loads the Inbox and the lists',
    build: () => cubit({'Tick/Lists/Groceries.md': ''}),
    act: (cubit) => cubit.load(),
    expect: () => [
      [inbox, groceries],
    ],
  );

  blocTest<ListsCubit, List<ListRef>?>(
    'creates a list and reloads',
    build: cubit,
    act: (cubit) async {
      await cubit.load();
      expect(await cubit.create('Groceries'), groceries);
    },
    expect: () => [
      [inbox],
      [inbox, groceries],
    ],
    verify: (_) => expect(vault.files['Tick/Lists/Groceries.md'], ''),
  );

  blocTest<ListsCubit, List<ListRef>?>(
    'throws for a taken name and keeps the lists',
    build: () => cubit({'Tick/Lists/Groceries.md': ''}),
    act: (cubit) async {
      await cubit.load();
      await expectLater(cubit.create('groceries'), throwsArgumentError);
    },
    expect: () => [
      [inbox, groceries],
    ],
  );
}
