import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/screens/search/cubit/search_cubit.dart';

void main() {
  const groceries = ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries');
  const gifts = ListRef(path: 'Tick/Lists/Gift ideas.md', name: 'Gift ideas');

  late SearchCubit search;

  setUp(() async {
    search = SearchCubit(
      ListsRepository(
        InMemoryVaultRepository({
          'Tick/Lists/Inbox.md': '- [ ] call mum ^c\n- [x] buy milk ^b\n',
          'Tick/Lists/Groceries.md':
              '# Shop\n- [ ] Oat milk ^o\n- [ ] eggs ^e\n',
          'Tick/Lists/Gift ideas.md': '- [ ] book for Sam ^s\n',
        }),
      ),
    );
    await search.load();
  });
  tearDown(() => search.close());

  test('finds nothing for an empty query', () {
    final results = search.search('  ');
    expect(results.lists, isEmpty);
    expect(results.items, isEmpty);
  });

  test('finds items in every list, ignoring case, open ones first', () {
    final results = search.search('MILK');

    expect(results.items, [
      (list: groceries, item: const TaskItem('Oat milk', id: 'o')),
      (
        list: ListRef.inbox,
        item: const TaskItem('buy milk', done: true, id: 'b'),
      ),
    ]);
  });

  test('finds lists by name', () {
    final results = search.search('gi');
    expect(results.lists, [gifts]);
  });

  test('finds nothing before the lists load', () {
    final unloaded = SearchCubit(ListsRepository(InMemoryVaultRepository()));
    addTearDown(unloaded.close);
    expect(unloaded.search('milk').items, isEmpty);
  });

  test('closing before the lists load is fine', () async {
    final closing = SearchCubit(
      ListsRepository(
        InMemoryVaultRepository({'Tick/Lists/Inbox.md': '- [ ] a\n'}),
      ),
    );
    final loading = closing.load();
    await closing.close();
    await loading; // no "emit after close" error
    expect(closing.state, isNull);
  });
}
