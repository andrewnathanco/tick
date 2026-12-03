import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/components/sized_tab_view.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/models/vault.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/settings/settings_sheet.dart';

void main() {
  const groceries = ListRef(path: 'Lists/Groceries.md', name: 'Groceries');
  const shopping = ListRef(path: 'Lists/Shopping.md', name: 'Shopping');

  late InMemoryVaultRepository vault;
  late VaultSettingsCubit settings;
  late CommandsCubit commands;
  ListChange? change;

  // created inside each test, so saves run on its simulated clock
  Future<void> openSettings(
    WidgetTester tester,
    ListRef list, {
    ListRef defaultList = ListRef.inbox,
    List<CommandAction> actions = const [],
    Vault open = const Vault(id: 'Personal', name: 'Personal'),
  }) async {
    vault = InMemoryVaultRepository({
      'Inbox.md': '',
      'Lists/Groceries.md': '- [ ] milk\n- [ ] eggs\n',
      'Lists/Work.md': '',
    });
    settings = VaultSettingsCubit(VaultSettingsRepository(vault));
    addTearDown(settings.close);
    await settings.load();
    await settings.setDefaultList(defaultList);
    commands = CommandsCubit(CommandsRepository(vault));
    addTearDown(commands.close);
    for (final (index, action) in actions.indexed) {
      await commands.create(
        name: 'Command $index',
        chain: [index],
        symbol: const EmojiSymbol('⭐'),
        action: action,
      );
    }
    change = null;

    // a tall screen, so the whole sheet fits
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RepositoryProvider.value(
        value: ListsRepository(vault),
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: settings),
            BlocProvider.value(value: commands),
            BlocProvider(create: (_) => AppCubit(vault: open)),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async =>
                      change = await showSettingsSheet(context, list: list),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Switch defaultSwitch(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch));

  group('list tab', () {
    testWidgets('opens first, named after the list', (tester) async {
      await openSettings(tester, groceries);

      expect(find.widgetWithText(Tab, 'Groceries'), findsOneWidget);
      expect(find.text('Rename'), findsOneWidget);
      expect(find.text('Delete list'), findsOneWidget);
      expect(find.text('Switch vault'), findsNothing);
    });

    testWidgets('makes the list the default, and back to the Inbox', (
      tester,
    ) async {
      await openSettings(tester, groceries);
      expect(defaultSwitch(tester).value, isFalse);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(settings.state?.defaultList, groceries);
      expect(defaultSwitch(tester).value, isTrue);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(settings.state?.defaultList, ListRef.inbox);
    });

    testWidgets('the Inbox stays the default and can not be renamed', (
      tester,
    ) async {
      await openSettings(tester, ListRef.inbox);

      expect(defaultSwitch(tester).value, isTrue);
      expect(defaultSwitch(tester).onChanged, isNull);
      expect(find.text('Rename'), findsNothing);
      expect(find.text('Delete list'), findsNothing);
    });

    testWidgets('renames the list, and the default follows it', (tester) async {
      await openSettings(tester, groceries, defaultList: groceries);
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Shopping');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
      await tester.pumpAndSettle();

      expect(vault.files['Lists/Shopping.md'], '- [ ] milk\n- [ ] eggs\n');
      expect(vault.files.containsKey('Lists/Groceries.md'), isFalse);
      expect(settings.state?.defaultList, shopping);
      expect(change?.show, shopping);
      expect(find.text('Settings'), findsNothing); // closed
    });

    testWidgets('flags a taken name while typing', (tester) async {
      await openSettings(tester, groceries);
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'work');
      await tester.pump();

      expect(
        find.text('There\'s already a list called "work"'),
        findsOneWidget,
      );
      final rename = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Rename'),
      );
      expect(rename.onPressed, isNull);
    });

    testWidgets('deletes the list after confirming', (tester) async {
      await openSettings(tester, groceries, defaultList: groceries);
      await tester.tap(find.text('Delete list'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'This deletes the list and its 2 items. It can\'t be undone.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Delete list'));
      await tester.pumpAndSettle();

      expect(vault.files.containsKey('Lists/Groceries.md'), isFalse);
      expect(settings.state?.defaultList, ListRef.inbox);
      expect(change?.show, ListRef.inbox);
      expect(change?.message, 'Deleted "Groceries"');
    });

    testWidgets('keeps the list when delete is cancelled', (tester) async {
      await openSettings(tester, groceries);
      await tester.tap(find.text('Delete list'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(vault.files.containsKey('Lists/Groceries.md'), isTrue);
      expect(find.text('Settings'), findsOneWidget); // still open
    });
  });

  group('commands', () {
    testWidgets('renaming a list moves its commands too', (tester) async {
      await openSettings(
        tester,
        groceries,
        actions: [const OpenListAction('Lists/Groceries.md')],
      );
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Shopping');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
      await tester.pumpAndSettle();

      expect(
        commands.state.single.action,
        const OpenListAction('Lists/Shopping.md'),
      );
    });

    testWidgets('deleting a list deletes the commands using it', (
      tester,
    ) async {
      await openSettings(
        tester,
        groceries,
        actions: [
          const OpenListAction('Lists/Groceries.md'),
          const AddToListAction('Inbox.md'),
          const AddToListAction('Lists/Groceries.md'),
        ],
      );
      await tester.tap(find.text('Delete list'));
      await tester.pumpAndSettle();

      expect(
        find.text('2 commands use this list and will be deleted too:'),
        findsOneWidget,
      );
      await tester.tap(
        find.widgetWithText(FilledButton, 'Delete list and 2 commands'),
      );
      await tester.pumpAndSettle();

      expect(vault.files.containsKey('Lists/Groceries.md'), isFalse);
      expect(commands.state.single.action, const AddToListAction('Inbox.md'));
      expect(change?.message, 'Deleted "Groceries" and 2 commands');
    });

    testWidgets('cancelling keeps the list and its commands', (tester) async {
      await openSettings(
        tester,
        groceries,
        actions: [const OpenListAction('Lists/Groceries.md')],
      );
      await tester.tap(find.text('Delete list'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(vault.files.containsKey('Lists/Groceries.md'), isTrue);
      expect(commands.state, hasLength(1));
    });
  });

  group('app tab', () {
    testWidgets('a linked vault is removed, never deleted', (tester) async {
      await openSettings(
        tester,
        groceries,
        open: const Vault(id: 'linked:1', name: 'Notes', bookmark: 'b'),
      );
      await tester.tap(find.text('App'));
      await tester.pumpAndSettle();

      expect(find.text('Remove from Tick'), findsOneWidget);
      expect(find.text('Delete vault'), findsNothing);
    });

    testWidgets('a vault in Tick can be deleted', (tester) async {
      await openSettings(tester, groceries);
      await tester.tap(find.text('App'));
      await tester.pumpAndSettle();

      expect(find.text('Delete vault'), findsOneWidget);
      expect(find.text('Remove from Tick'), findsNothing);
    });

    testWidgets('swiping left shows it', (tester) async {
      await openSettings(tester, groceries);
      await tester.fling(
        find.byType(SizedTabView),
        const Offset(-400, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('Switch vault'), findsOneWidget);
      expect(find.text('Rename'), findsNothing);
      // the tab bar followed the swipe
      expect(tester.widget<TabBar>(find.byType(TabBar)).controller?.index, 1);
    });

    testWidgets('the sheet is only as tall as the tab showing', (tester) async {
      await openSettings(tester, groceries);
      final listHeight = tester.getSize(find.byType(SizedTabView)).height;

      await tester.tap(find.text('App'));
      await tester.pumpAndSettle();
      final appHeight = tester.getSize(find.byType(SizedTabView)).height;

      // the list tab has two short sections; the app tab has four
      expect(listHeight, lessThan(appHeight));
      expect(find.text('Danger zone'), findsOneWidget); // not cut off
    });

    testWidgets('has the app-wide settings', (tester) async {
      await openSettings(tester, groceries);
      await tester.tap(find.text('App'));
      await tester.pumpAndSettle();

      expect(find.text('Switch vault'), findsOneWidget);
      expect(find.text('Rename'), findsNothing);
    });

    testWidgets('picks the default list', (tester) async {
      await openSettings(tester, ListRef.inbox);
      await tester.tap(find.text('App'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Default list'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Work'));
      await tester.pumpAndSettle();

      expect(settings.state?.defaultList.name, 'Work');
      expect(find.text('Work'), findsOneWidget); // shown on the tile
    });
  });
}
