import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/list_picker/list_picker_sheet.dart';

void main() {
  const inbox = ListRef(path: 'Tick/Lists/Inbox.md', name: 'Inbox');

  late InMemoryVaultRepository vault;
  ListRef? picked;

  // created inside each test, so the repository's saves run on the test's
  // simulated clock
  Future<void> openPicker(WidgetTester tester) async {
    vault = InMemoryVaultRepository({
      'Tick/Lists/Inbox.md': '',
      'Tick/Lists/Groceries.md': '---\ntick-icon: "🛒"\n---\n',
      'Tick/Lists/Work.md': '',
    });
    picked = null;

    await tester.pumpWidget(
      RepositoryProvider.value(
        value: ListsRepository(vault),
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async =>
                    picked = await showListPicker(context, current: inbox),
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

  testWidgets('shows every list and the new list button', (tester) async {
    await openPicker(tester);

    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('New list'), findsOneWidget);
  });

  testWidgets('shows each list\'s icon, or the default', (tester) async {
    await openPicker(tester);
    expect(find.text('🛒'), findsOneWidget); // Groceries
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    expect(find.byIcon(Icons.list), findsOneWidget); // Work
  });

  testWidgets('picks a list', (tester) async {
    await openPicker(tester);
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();

    expect(picked, const ListRef(path: 'Tick/Lists/Work.md', name: 'Work'));
  });

  testWidgets('filters by what is typed, ignoring case', (tester) async {
    await openPicker(tester);
    await tester.enterText(find.byType(TextField), 'gro');
    await tester.pump();

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Work'), findsNothing);
    expect(find.text('Inbox'), findsNothing);
    expect(find.text('Create "gro"'), findsOneWidget);
  });

  testWidgets('does not offer to create a name that exists', (tester) async {
    await openPicker(tester);
    await tester.enterText(find.byType(TextField), 'work');
    await tester.pump();

    expect(find.textContaining('Create'), findsNothing);
  });

  testWidgets('creates a list and picks it', (tester) async {
    await openPicker(tester);
    await tester.enterText(find.byType(TextField), 'Books');
    await tester.pump();
    await tester.tap(find.text('Create "Books"'));
    await tester.pumpAndSettle();

    expect(vault.files['Tick/Lists/Books.md'], '');
    expect(picked, const ListRef(path: 'Tick/Lists/Books.md', name: 'Books'));
  });

  testWidgets('the keyboard opens an exact match instead of creating', (
    tester,
  ) async {
    await openPicker(tester);
    await tester.enterText(find.byType(TextField), 'groceries');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(picked?.name, 'Groceries');
    expect(vault.files.length, 3);
  });

  testWidgets('explains a name that is not allowed', (tester) async {
    await openPicker(tester);
    await tester.enterText(find.byType(TextField), 'a/b');
    await tester.pump();
    await tester.tap(find.text('Create "a/b"'));
    await tester.pumpAndSettle();

    expect(find.textContaining('can\'t start with'), findsOneWidget);
    expect(picked, isNull);
  });
}
