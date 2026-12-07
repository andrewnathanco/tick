import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';
import 'package:tick/screens/list/item_sheet.dart';
import 'package:tick/screens/list/task_list_view.dart';

import '../../helpers/clock.dart';

void main() {
  late InMemoryVaultRepository vault;

  // created inside each test, so the repository's queued saves run on the
  // test's simulated clock
  Future<void> showInbox(
    WidgetTester tester, {
    VoidCallback? onTitleTap,
    String file = '- [ ] milk ^m\n- [ ] eggs ^e\n',
  }) async {
    vault = InMemoryVaultRepository({'Tick/Lists/Inbox.md': file});
    final inbox = ListCubit(
      ListsRepository(vault, now: testNow, newId: countingIds()),
      'Tick/Lists/Inbox.md',
    );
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

    expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [x] milk$updatedStamp ^m\n- [ ] eggs ^e\n',
    );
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

    expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] eggs ^e\n');
    expect(find.text('Deleted "milk"'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [ ] milk ^m\n- [ ] eggs ^e\n',
    );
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

    expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [ ] milk ^m\n- [x] eggs$updatedStamp ^e\n',
    );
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

    expect(
      vault.files['Tick/Lists/Inbox.md'],
      '- [ ] milk ^m\n- [ ] ten eggs$updatedStamp ^e\n',
    );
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

  testWidgets('the item sheet shows when an item was added and updated', (
    tester,
  ) async {
    await showInbox(
      tester,
      file:
          '- [ ] milk [added:: 2025-03-04T14:32] [updated:: 2025-03-05T08:05] ^m\n'
          '- [ ] eggs ^e\n',
    );
    await openItem(tester, 'milk');
    expect(
      find.text('Added 4 Mar 2025, 14:32 · Updated 5 Mar 2025, 08:05'),
      findsOneWidget,
    );
  });

  testWidgets('the item sheet leaves out times it does not know', (
    tester,
  ) async {
    await showInbox(tester);
    await openItem(tester, 'eggs');
    expect(find.textContaining('Added'), findsNothing);
    expect(find.textContaining('Updated'), findsNothing);
  });

  testWidgets('Undo puts a deleted line back exactly, times included', (
    tester,
  ) async {
    const file = '- [ ] milk ^m\n  * [x] eggs [added:: 2025-03-04T14:32] ^e\n';
    await showInbox(tester, file: file);
    await openItem(tester, 'eggs');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(vault.files['Tick/Lists/Inbox.md'], file);
  });

  group('formatWhen', () {
    final now = DateTime(2026, 12, 3, 18);

    test('says today and yesterday', () {
      expect(formatWhen(DateTime(2026, 12, 3, 9, 5), now: now), 'today, 09:05');
      expect(
        formatWhen(DateTime(2026, 12, 2, 23, 59), now: now),
        'yesterday, 23:59',
      );
    });

    test('leaves out the year when it is this year', () {
      expect(formatWhen(DateTime(2026, 1, 30, 14), now: now), '30 Jan, 14:00');
      expect(
        formatWhen(DateTime(2025, 12, 31, 14), now: now),
        '31 Dec 2025, 14:00',
      );
    });
  });
  group('title icon', () {
    testWidgets('shows the list\'s own icon', (tester) async {
      await showInbox(
        tester,
        file: '---\ntick-icon: "🛒"\n---\n- [ ] milk ^m\n',
      );
      expect(find.text('🛒'), findsOneWidget);
    });

    testWidgets('shows none without one, or a default', (tester) async {
      await showInbox(tester);
      expect(find.byIcon(Icons.inbox_outlined), findsNothing);
    });
  });

  group('hiding done items', () {
    const hidden = '---\ntick-hide-done: true\n---\n';

    testWidgets('shows everything by default', (tester) async {
      await showInbox(tester, file: '- [x] milk ^m\n- [ ] eggs ^e\n');
      expect(find.text('milk'), findsOneWidget);
      expect(find.text('eggs'), findsOneWidget);
    });

    testWidgets('leaves out items already done', (tester) async {
      await showInbox(tester, file: '$hidden- [x] milk ^m\n- [ ] eggs ^e\n');
      expect(find.text('milk'), findsNothing);
      expect(find.text('eggs'), findsOneWidget);
    });

    testWidgets('changes go to the right item past hidden ones', (
      tester,
    ) async {
      await showInbox(tester, file: '$hidden- [x] milk ^m\n- [ ] eggs ^e\n');
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();

      expect(
        vault.files['Tick/Lists/Inbox.md'],
        '$hidden- [x] milk ^m\n- [x] eggs$updatedStamp ^e\n',
      );
    });

    testWidgets('an item ticked off here stays, struck through', (
      tester,
    ) async {
      await showInbox(tester, file: '$hidden- [ ] milk ^m\n- [ ] eggs ^e\n');
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();

      expect(find.text('milk'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('milk')).style?.decoration,
        TextDecoration.lineThrough,
      );
    });

    testWidgets('says when everything is done', (tester) async {
      await showInbox(tester, file: '$hidden- [x] milk ^m\n');
      expect(find.text('All done'), findsOneWidget);
      expect(find.text('Nothing here yet'), findsNothing);
    });
  });
}
