import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/screens/search/cubit/search_cubit.dart';
import 'package:tick/screens/search/search_sheet.dart';

void main() {
  SearchPick? picked;

  Future<void> openSearch(WidgetTester tester) async {
    picked = null;
    final vault = InMemoryVaultRepository({
      'Tick/Lists/Inbox.md': '- [ ] call mum\n- [x] buy milk\n',
      'Tick/Lists/Groceries.md': '- [ ] Oat milk\n',
    });

    await tester.pumpWidget(
      RepositoryProvider.value(
        value: ListsRepository(vault),
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => picked = await showSearchSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// The plain text of every rich text showing (results bold their match,
  /// so each is split into pieces).
  List<String> texts(WidgetTester tester) => [
    for (final element in find.byType(RichText).evaluate())
      (element.widget as RichText).text.toPlainText(),
  ];

  testWidgets('suggests what to search before typing', (tester) async {
    await openSearch(tester);
    expect(find.text('Find items and lists by name.'), findsOneWidget);
  });

  testWidgets('shows matches grouped by list, open items first', (
    tester,
  ) async {
    await openSearch(tester);
    await tester.enterText(find.byType(TextField), 'milk');
    await tester.pump();

    final shown = texts(tester);
    expect(shown, containsAllInOrder(['Groceries', 'Oat milk']));
    expect(shown, containsAllInOrder(['Inbox', 'buy milk']));
    expect(shown.indexOf('Oat milk'), lessThan(shown.indexOf('buy milk')));
    expect(shown, isNot(contains('call mum')));
  });

  testWidgets('says when nothing matches', (tester) async {
    await openSearch(tester);
    await tester.enterText(find.byType(TextField), 'zebra');
    await tester.pump();

    expect(find.text('Nothing matches "zebra".'), findsOneWidget);
  });

  testWidgets('tapping an item returns it and its list', (tester) async {
    await openSearch(tester);
    await tester.enterText(find.byType(TextField), 'oat');
    await tester.pump();
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    expect(
      picked?.list,
      const ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries'),
    );
    expect(picked?.hit?.item, const TaskItem('Oat milk'));
    expect(picked?.hit?.index, 0);
  });

  testWidgets('tapping a list returns it', (tester) async {
    await openSearch(tester);
    await tester.enterText(find.byType(TextField), 'groc');
    await tester.pump();
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    expect(picked?.list.name, 'Groceries');
    expect(picked?.hit, isNull);
  });
}
