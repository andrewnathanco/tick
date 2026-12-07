import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/capture/capture_sheet.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';

import '../../helpers/clock.dart';

void main() {
  late InMemoryVaultRepository vault;
  late ListCubit inbox;

  // created inside each test, so the repository's queued saves run on the
  // test's simulated clock
  Future<void> openSheet(WidgetTester tester) async {
    vault = InMemoryVaultRepository({'Tick/Lists/Inbox.md': '- [ ] milk ^m\n'});
    inbox = ListCubit(
      ListsRepository(vault, now: testNow, newId: countingIds()),
      'Tick/Lists/Inbox.md',
    );
    addTearDown(inbox.close);
    await inbox.load();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showCaptureSheet(context, list: inbox, listName: 'Inbox'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  FilledButton addButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Add'));

  testWidgets('adds to the bottom of the Inbox from the keyboard', (
    tester,
  ) async {
    await openSheet(tester);
    await tester.enterText(find.byType(TextField), 'eggs');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();

    expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [ ] milk ^m\n- [ ] eggs$addedStamp ^id1\n',
    );
    expect(find.text('Added: eggs'), findsOneWidget);
  });

  testWidgets('stays open with an empty field, ready for the next item', (
    tester,
  ) async {
    await openSheet(tester);
    await tester.enterText(find.byType(TextField), 'eggs');
    await tester.pump(); // let the Add button enable
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Add to Inbox'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);

    await tester.enterText(find.byType(TextField), 'bread');
    await tester.pump(); // let the Add button enable
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [ ] milk ^m\n- [ ] eggs$addedStamp ^id1\n- [ ] bread$addedStamp ^id2\n',
    );
  });

  testWidgets('adds each pasted line as its own item', (tester) async {
    await openSheet(tester);
    await tester.enterText(find.byType(TextField), '- eggs\n- bread\njam');
    await tester.pump(); // let the Add button enable
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [ ] milk ^m\n- [ ] eggs$addedStamp ^id1\n- [ ] bread$addedStamp ^id2\n'
      '- [ ] jam$addedStamp ^id3\n',
    );
    expect(find.text('Added 3 items'), findsOneWidget);
  });

  testWidgets('cannot add blank text', (tester) async {
    await openSheet(tester);
    expect(addButton(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(addButton(tester).onPressed, isNull);
    expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] milk ^m\n');
  });
}
