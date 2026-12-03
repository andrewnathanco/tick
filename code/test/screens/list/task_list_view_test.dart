import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';
import 'package:tick/screens/list/task_list_view.dart';

void main() {
  late InMemoryVaultRepository vault;

  // created inside each test, so the repository's queued saves run on the
  // test's simulated clock
  Future<void> showInbox(
    WidgetTester tester, {
    VoidCallback? onTitleTap,
  }) async {
    vault = InMemoryVaultRepository({'Inbox.md': '- [ ] milk\n- [ ] eggs\n'});
    final inbox = ListCubit(ListsRepository(vault), 'Inbox.md');
    addTearDown(inbox.close);
    await inbox.load();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider.value(
            value: inbox,
            child: TaskListView(title: 'Inbox', onTitleTap: onTitleTap),
          ),
        ),
      ),
    );
  }

  Future<void> openItem(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('the checkbox ticks an item off without opening it', (
    tester,
  ) async {
    await showInbox(tester);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(vault.files['Inbox.md'], '- [x] milk\n- [ ] eggs\n');
    expect(find.text('Delete'), findsNothing);
  });

  testWidgets('tapping the text opens the item sheet', (tester) async {
    await showInbox(tester);
    await openItem(tester, 'eggs');

    expect(find.text('In Inbox · Open'), findsOneWidget);
    expect(find.text('Mark as done'), findsOneWidget);
    expect(find.text('Copy text'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('deletes straight away, and Undo puts it back', (tester) async {
    await showInbox(tester);
    await openItem(tester, 'milk');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(vault.files['Inbox.md'], '- [ ] eggs\n');
    expect(find.text('Deleted "milk"'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(vault.files['Inbox.md'], '- [ ] milk\n- [ ] eggs\n');
  });

  testWidgets('the undo message goes away on its own', (tester) async {
    await showInbox(tester);
    await openItem(tester, 'milk');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(find.text('Deleted "milk"'), findsNothing);
  });

  testWidgets('marks an item done from the sheet', (tester) async {
    await showInbox(tester);
    await openItem(tester, 'eggs');
    await tester.tap(find.text('Mark as done'));
    await tester.pumpAndSettle();

    expect(vault.files['Inbox.md'], '- [ ] milk\n- [x] eggs\n');
    expect(find.text('Mark as done'), findsNothing); // sheet closed
  });

  testWidgets('saves an edit once the text changes', (tester) async {
    await showInbox(tester);
    await openItem(tester, 'eggs');
    expect(find.text('Save'), findsNothing);

    await tester.enterText(find.byType(TextField), 'ten eggs');
    await tester.pump(); // let Save appear
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(vault.files['Inbox.md'], '- [ ] milk\n- [ ] ten eggs\n');
    expect(find.text('Delete'), findsNothing); // sheet closed
  });

  testWidgets('the title only has a chevron when it can be tapped', (
    tester,
  ) async {
    await showInbox(tester);
    expect(find.byIcon(Icons.keyboard_arrow_down), findsNothing);

    var tapped = false;
    await showInbox(tester, onTitleTap: () => tapped = true);
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    expect(tapped, isTrue);
  });
}
