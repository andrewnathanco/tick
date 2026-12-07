import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/theme_mode_cubit.dart';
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

import '../../helpers/fake_device_settings.dart';

void main() {
  late ThemeModeCubit themeMode;
  const groceries = ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries');
  const shopping = ListRef(path: 'Tick/Lists/Shopping.md', name: 'Shopping');

  late InMemoryVaultRepository vault;
  late VaultSettingsCubit settings;
  late CommandsCubit commands;
  ListChange? change;
  ListRef? renamed;

  // created inside each test, so saves run on its simulated clock
  Future<void> openSettings(
    WidgetTester tester,
    ListRef list, {
    ListRef defaultList = ListRef.inbox,
    List<CommandAction> actions = const [],
    bool hideDone = false,
    Vault open = const Vault(id: 'Personal', name: 'Personal'),
    SettingsTab tab = SettingsTab.list,
  }) async {
    vault = InMemoryVaultRepository({
      'Tick/Lists/Inbox.md': '',
      'Tick/Lists/Groceries.md':
          '${hideDone ? '---\ntick-hide-done: true\n---\n' : ''}'
          '- [ ] milk ^m\n- [ ] eggs ^e\n',
      'Tick/Lists/Work.md': '',
    });
    settings = VaultSettingsCubit(VaultSettingsRepository(vault));
    addTearDown(settings.close);
    themeMode = fakeThemeMode();
    addTearDown(themeMode.close);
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
    renamed = null;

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
            BlocProvider.value(value: themeMode),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async => change = await showSettingsSheet(
                    context,
                    list: list,
                    onRenamed: (list) => renamed = list,
                    tab: tab,
                  ),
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

  /// The switch on the tile labelled [label].
  Finder switchOf(String label) => find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(ListTile)),
    matching: find.byType(Switch),
  );

  final defaultFinder = switchOf('Default list');
  final hideDoneFinder = switchOf('Hide done items');

  Switch defaultSwitch(WidgetTester tester) =>
      tester.widget<Switch>(defaultFinder);

  group('list tab', () {
    group('icon', () {
      /// Opens the icon picker and taps [choice], among the emoji if
      /// [emoji].
      Future<void> pickIcon(
        WidgetTester tester,
        Finder choice, {
        bool emoji = true,
      }) async {
        await tester.tap(find.text('Icon'));
        await tester.pumpAndSettle();
        if (emoji) {
          await tester.tap(find.text('Emoji'));
          await tester.pumpAndSettle();
        }
        await tester.tap(choice);
        await tester.pumpAndSettle();
      }

      testWidgets('shows the default until one is picked', (tester) async {
        await openSettings(tester, groceries);
        expect(
          find.descendant(
            of: find.ancestor(
              of: find.text('Icon'),
              matching: find.byType(ListTile),
            ),
            matching: find.byIcon(Icons.list),
          ),
          findsOneWidget,
        );
      });

      testWidgets('saves an emoji in the list\'s frontmatter', (tester) async {
        await openSettings(tester, groceries);
        await pickIcon(tester, find.text('🛒'));

        expect(
          vault.files['Tick/Lists/Groceries.md'],
          '---\ntick-icon: "🛒"\n---\n- [ ] milk ^m\n- [ ] eggs ^e\n',
        );
        expect(find.text('🛒'), findsOneWidget); // on the tile
      });

      testWidgets('saves an icon by name', (tester) async {
        await openSettings(tester, groceries);
        await pickIcon(
          tester,
          find.byIcon(Icons.shopping_cart_outlined),
          emoji: false, // a list without its own opens on the icons
        );

        expect(
          vault.files['Tick/Lists/Groceries.md'],
          startsWith('---\ntick-icon: cart\n---\n'),
        );
      });

      testWidgets('goes back to the default', (tester) async {
        await openSettings(tester, groceries);
        await pickIcon(tester, find.text('🛒'));
        await pickIcon(tester, find.text('Use the default icon'), emoji: false);

        expect(
          vault.files['Tick/Lists/Groceries.md'],
          '- [ ] milk ^m\n- [ ] eggs ^e\n',
        );
      });
    });

    testWidgets('opens first, with the list\'s name to edit', (tester) async {
      await openSettings(tester, groceries);

      expect(tester.widget<TabBar>(find.byType(TabBar)).controller?.index, 0);
      expect(find.widgetWithText(TextField, 'Groceries'), findsOneWidget);
      expect(find.text('Delete list'), findsOneWidget);
      expect(find.text('Switch vault'), findsNothing);
    });

    testWidgets('opens on the app tab when asked', (tester) async {
      await openSettings(tester, groceries, tab: SettingsTab.app);

      expect(tester.widget<TabBar>(find.byType(TabBar)).controller?.index, 1);
      expect(find.text('Switch vault'), findsOneWidget);
    });

    testWidgets('makes the list the default, and back to the Inbox', (
      tester,
    ) async {
      await openSettings(tester, groceries);
      expect(defaultSwitch(tester).value, isFalse);

      await tester.tap(defaultFinder);
      await tester.pumpAndSettle();
      expect(settings.state?.defaultList, groceries);
      expect(defaultSwitch(tester).value, isTrue);

      await tester.tap(defaultFinder);
      await tester.pumpAndSettle();
      expect(settings.state?.defaultList, ListRef.inbox);
    });

    testWidgets('the Inbox stays the default and can not be renamed', (
      tester,
    ) async {
      await openSettings(tester, ListRef.inbox);

      expect(defaultSwitch(tester).value, isTrue);
      expect(defaultSwitch(tester).onChanged, isNull);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(find.text('The Inbox can\'t be renamed'), findsOneWidget);
      expect(find.text('Delete list'), findsNothing);
    });

    testWidgets('renames the list, and the default follows it', (tester) async {
      await openSettings(tester, groceries, defaultList: groceries);
      await tester.enterText(find.byType(TextField), 'Shopping');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(
        vault.files['Tick/Lists/Shopping.md'],
        '- [ ] milk ^m\n- [ ] eggs ^e\n',
      );
      expect(vault.files.containsKey('Tick/Lists/Groceries.md'), isFalse);
      expect(settings.state?.defaultList, shopping);
      expect(renamed, shopping);
    });

    testWidgets('stays open after a rename, on the new name', (tester) async {
      await openSettings(tester, groceries);
      await tester.enterText(find.byType(TextField), 'Shopping');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget); // still open
      expect(find.widgetWithText(TextField, 'Shopping'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing); // nothing to save
      expect(find.textContaining('Renamed'), findsNothing); // no message

      // and the rest of the tab acts on the renamed list
      await tester.tap(defaultFinder);
      await tester.pumpAndSettle();
      expect(settings.state?.defaultList, shopping);

      Navigator.of(tester.element(find.text('Default list'))).pop();
      await tester.pumpAndSettle();
      expect(change, isNull); // a rename isn't a change to act on at close
    });

    testWidgets('can rename twice', (tester) async {
      await openSettings(tester, groceries);
      for (final name in ['Shopping', 'Market']) {
        await tester.enterText(find.byType(TextField), name);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      expect(
        renamed,
        const ListRef(path: 'Tick/Lists/Market.md', name: 'Market'),
      );
      expect(vault.files.keys, contains('Tick/Lists/Market.md'));
      expect(vault.files.keys, isNot(contains('Tick/Lists/Shopping.md')));
    });

    testWidgets('flags a taken name while typing', (tester) async {
      await openSettings(tester, groceries);
      await tester.enterText(find.byType(TextField), 'work');
      await tester.pump();

      expect(
        find.text('There\'s already a list called "work"'),
        findsOneWidget,
      );
      final rename = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.check),
      );
      expect(rename.onPressed, isNull);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(vault.files.containsKey('Tick/Lists/Groceries.md'), isTrue);
      expect(find.text('Settings'), findsOneWidget); // still open
    });

    testWidgets('shows the rename button only once the name changes', (
      tester,
    ) async {
      await openSettings(tester, groceries);
      expect(find.byIcon(Icons.check), findsNothing);

      await tester.enterText(find.byType(TextField), 'Groceries ');
      await tester.pump();
      expect(find.byIcon(Icons.check), findsNothing); // same name

      await tester.enterText(find.byType(TextField), 'Shopping');
      await tester.pump();
      expect(find.byIcon(Icons.check), findsOneWidget);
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

      expect(vault.files.containsKey('Tick/Lists/Groceries.md'), isFalse);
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

      expect(vault.files.containsKey('Tick/Lists/Groceries.md'), isTrue);
      expect(find.text('Settings'), findsOneWidget); // still open
    });

    group('hide done items', () {
      const hidden = '---\ntick-hide-done: true\n---\n';

      testWidgets('is off to start with', (tester) async {
        await openSettings(tester, groceries);
        expect(tester.widget<Switch>(hideDoneFinder).value, isFalse);
      });

      testWidgets('turns on and off, saved in the list\'s frontmatter', (
        tester,
      ) async {
        await openSettings(tester, groceries);
        await tester.tap(hideDoneFinder);
        await tester.pumpAndSettle();

        expect(tester.widget<Switch>(hideDoneFinder).value, isTrue);
        expect(
          vault.files['Tick/Lists/Groceries.md'],
          '$hidden- [ ] milk ^m\n- [ ] eggs ^e\n',
        );
        expect(vault.files['Tick/Lists/Inbox.md'], ''); // only that list

        await tester.tap(find.text('Hide done items'));
        await tester.pumpAndSettle();
        expect(tester.widget<Switch>(hideDoneFinder).value, isFalse);
        expect(
          vault.files['Tick/Lists/Groceries.md'],
          '- [ ] milk ^m\n- [ ] eggs ^e\n',
        );
      });

      testWidgets('shows what\'s in the file', (tester) async {
        await openSettings(tester, groceries, hideDone: true);
        expect(tester.widget<Switch>(hideDoneFinder).value, isTrue);
      });

      testWidgets('the Inbox can hide them too', (tester) async {
        await openSettings(tester, ListRef.inbox);
        await tester.tap(hideDoneFinder);
        await tester.pumpAndSettle();

        expect(vault.files['Tick/Lists/Inbox.md'], hidden);
      });

      testWidgets('goes with the list when it\'s renamed', (tester) async {
        await openSettings(tester, groceries, hideDone: true);
        await tester.enterText(find.byType(TextField), 'Shopping');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(vault.files['Tick/Lists/Shopping.md'], startsWith(hidden));
        expect(tester.widget<Switch>(hideDoneFinder).value, isTrue);
      });
    });
  });

  group('commands', () {
    testWidgets('renaming a list moves its commands too', (tester) async {
      await openSettings(
        tester,
        groceries,
        actions: [const OpenListAction('Tick/Lists/Groceries.md')],
      );
      await tester.enterText(find.byType(TextField), 'Shopping');
      await tester.pump();
      await tester.tap(find.byTooltip('Rename')); // the check
      await tester.pumpAndSettle();

      expect(
        commands.state.single.action,
        const OpenListAction('Tick/Lists/Shopping.md'),
      );
    });

    testWidgets('deleting a list deletes the commands using it', (
      tester,
    ) async {
      await openSettings(
        tester,
        groceries,
        actions: [
          const OpenListAction('Tick/Lists/Groceries.md'),
          const AddToListAction('Tick/Lists/Inbox.md'),
          const AddToListAction('Tick/Lists/Groceries.md'),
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

      expect(vault.files.containsKey('Tick/Lists/Groceries.md'), isFalse);
      expect(
        commands.state.single.action,
        const AddToListAction('Tick/Lists/Inbox.md'),
      );
      expect(change?.message, 'Deleted "Groceries" and 2 commands');
    });

    testWidgets('cancelling keeps the list and its commands', (tester) async {
      await openSettings(
        tester,
        groceries,
        actions: [const OpenListAction('Tick/Lists/Groceries.md')],
      );
      await tester.tap(find.text('Delete list'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(vault.files.containsKey('Tick/Lists/Groceries.md'), isTrue);
      expect(commands.state, hasLength(1));
    });
  });

  group('app tab', () {
    testWidgets('switches between light, dark and the system', (tester) async {
      await openSettings(tester, groceries);
      await tester.tap(find.text('App'));
      await tester.pumpAndSettle();
      expect(themeMode.state, ThemeMode.system);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(themeMode.state, ThemeMode.dark);

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(themeMode.state, ThemeMode.light);
    });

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
      expect(find.text('Delete list'), findsNothing);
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
      expect(find.text('Delete list'), findsNothing);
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
