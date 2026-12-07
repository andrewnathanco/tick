import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/models/vault.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/home_screen.dart';
import 'package:tick/screens/home/widgets/command_pad.dart';
import 'package:tick/screens/settings/settings_tab.dart';
import 'package:tick/models/pad_feel.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

import '../../helpers/fake_device_settings.dart';

import '../../helpers/clock.dart';

void main() {
  late InMemoryVaultRepository vault;
  late DeviceSettingsCubit device;
  late VaultSettingsCubit settings;

  /// The home screen on the Inbox, with one command on dot 10 that does
  /// [action] (none if null, as if saved before actions existed).
  Future<void> showHome(WidgetTester tester, CommandAction? action) async {
    vault = InMemoryVaultRepository({
      'Tick/Lists/Inbox.md': '- [ ] milk ^m\n',
      'Tick/Lists/Groceries.md': '- [ ] eggs ^e\n',
    });
    settings = VaultSettingsCubit(VaultSettingsRepository(vault));
    final commands = CommandsCubit(CommandsRepository(vault));
    device = fakeDeviceSettings();
    addTearDown(settings.close);
    addTearDown(commands.close);
    addTearDown(device.close);
    await settings.load();
    const go = Command(
      id: 'go',
      name: 'Go',
      chain: [10],
      symbol: EmojiSymbol('⭐'),
    );
    await commands.replaceAll([
      if (action == null) go else go.copyWith(action: action),
    ]);

    await tester.pumpWidget(
      RepositoryProvider.value(
        value: ListsRepository(vault, now: testNow, newId: countingIds()),
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: settings),
            BlocProvider.value(value: commands),
            BlocProvider.value(value: device),
            BlocProvider(create: (_) => fakeThemeMode()),
            // settings, opened from the pad, show the open vault
            BlocProvider(
              create: (_) => AppCubit(
                vault: const Vault(id: 'V', name: 'V'),
              ),
            ),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Drags the button onto dot 10, rests there for [rest], and lets go,
  /// which runs the chain if the dot was added. By default it rests long
  /// enough to add the dot, but not to hold on it (which edits instead).
  ///
  /// With [pick], it moves on to that dot after resting and rests there
  /// before letting go: picking it, if a layer was locked in.
  Future<void> runCommand(
    WidgetTester tester, {
    Duration rest = const Duration(milliseconds: 100),
    int? pick,
    bool letGo = true,
  }) async {
    final pad = find.byType(CommandPad);
    final layout = PadLayout(tester.getSize(pad));
    Offset at(Offset point) => tester.getTopLeft(pad) + point;

    final gesture = await tester.startGesture(at(layout.home));
    Future<void> moveTo(Offset from, Offset to) async {
      for (var step = 1; step <= 10; step++) {
        await gesture.moveTo(at(Offset.lerp(from, to, step / 10)!));
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await moveTo(layout.home, layout.centerOf(10));
    await tester.pump(rest);
    if (pick != null) {
      await moveTo(layout.centerOf(10), layout.centerOf(pick));
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (!letGo) return;
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('open list switches to that list', (tester) async {
    await showHome(tester, const OpenListAction('Tick/Lists/Groceries.md'));
    expect(find.text('milk'), findsOneWidget);

    await runCommand(tester);

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('eggs'), findsOneWidget);
  });

  testWidgets('add to list captures there without leaving the list', (
    tester,
  ) async {
    await showHome(tester, const AddToListAction('Tick/Lists/Groceries.md'));
    await runCommand(tester);
    expect(find.text('Add to Groceries'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'bread');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();

    expect(
      vault.files['Tick/Lists/Groceries.md'],
      '- [ ] eggs ^e\n- [ ] bread$addedStamp ^id1\n',
    );
    await tester.tapAt(const Offset(10, 10)); // close the sheet
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsOneWidget); // still on the Inbox
  });

  testWidgets('a list deleted outside Tick gives a message', (tester) async {
    await showHome(tester, const OpenListAction('Tick/Lists/Gone.md'));
    await runCommand(tester);

    expect(find.text('"Gone" no longer exists'), findsOneWidget);
    expect(vault.files.containsKey('Tick/Lists/Gone.md'), isFalse);
  });

  testWidgets('a command without an action opens its settings', (tester) async {
    await showHome(tester, null);
    await runCommand(tester);

    expect(find.text('Edit command'), findsOneWidget);
    expect(find.text('Choose an action'), findsOneWidget);
  });

  testWidgets('create list asks for a name and shows the new list', (
    tester,
  ) async {
    await showHome(tester, const CreateListAction());
    await runCommand(tester);
    expect(find.text('New list'), findsOneWidget);

    // taken names are flagged before saving
    await tester.enterText(find.byType(TextField), 'groceries');
    await tester.pump();
    expect(
      find.text('There\'s already a list called "groceries"'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'Books');
    await tester.pump();
    await tester.tap(find.text('Create list'));
    await tester.pumpAndSettle();

    expect(vault.files['Tick/Lists/Books.md'], '');
    expect(find.text('Books'), findsOneWidget); // the title
    expect(find.text('Created "Books"'), findsOneWidget);
  });

  testWidgets('holding on the last dot edits the command instead', (
    tester,
  ) async {
    await showHome(tester, const OpenListAction('Tick/Lists/Groceries.md'));
    await runCommand(tester, rest: const Duration(milliseconds: 1150));

    expect(find.text('Edit command'), findsOneWidget);
    expect(find.text('milk'), findsOneWidget); // still on the Inbox behind
  });

  group('a command that picks a list', () {
    const pick = SelectListAction('Tick/Lists/Groceries.md');

    testWidgets('letting go straight away opens the list', (tester) async {
      await showHome(tester, pick);
      await runCommand(tester);

      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('eggs'), findsOneWidget);
    });

    testWidgets('holding shows its actions', (tester) async {
      await showHome(tester, pick);
      await runCommand(
        tester,
        rest: const Duration(milliseconds: 500),
        letGo: false,
      );

      expect(find.text('Add'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('picking Add captures into the list', (tester) async {
      await showHome(tester, pick);
      await runCommand(
        tester,
        rest: const Duration(milliseconds: 500),
        pick: TargetAction.add.defaultDot,
      );

      expect(find.text('Add to Groceries'), findsOneWidget);
    });

    testWidgets('letting go without picking opens the list', (tester) async {
      await showHome(tester, pick);
      await runCommand(tester, rest: const Duration(milliseconds: 500));

      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('Add'), findsNothing); // the layer's gone
    });

    testWidgets('holding on still edits the command', (tester) async {
      await showHome(tester, pick);
      await runCommand(tester, rest: const Duration(milliseconds: 1150));

      expect(find.text('Edit command'), findsOneWidget);
    });

    testWidgets('a command that doesn\'t pick a list has no actions', (
      tester,
    ) async {
      await showHome(tester, const OpenListAction('Tick/Lists/Groceries.md'));
      await runCommand(
        tester,
        rest: const Duration(milliseconds: 500),
        letGo: false,
      );

      expect(find.text('Add'), findsNothing);
    });
  });

  testWidgets('a timing changed in settings applies straight away', (
    tester,
  ) async {
    await showHome(tester, const OpenListAction('Tick/Lists/Groceries.md'));
    // dots now take 300 ms to select; the drag rests on one for 100
    await device.setPadFeel(
      const PadFeel(dot: DotFeel(select: Duration(milliseconds: 300))),
    );
    await tester.pump();

    await runCommand(tester, rest: const Duration(milliseconds: 100));

    expect(find.text('Inbox'), findsOneWidget); // no dot, so nothing ran
  });

  /// Sends the app to the background and brings it back.
  Future<void> leaveAndReturn(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  group('coming back to the app', () {
    testWidgets('shows changes made to the list outside Tick', (tester) async {
      await showHome(tester, const OpenListAction('Tick/Lists/Inbox.md'));
      expect(find.text('milk'), findsOneWidget);

      await vault.write(
        'Tick/Lists/Inbox.md',
        '- [ ] milk ^m\n- [ ] eggs ^e\n',
      ); // Obsidian
      await leaveAndReturn(tester);

      expect(find.text('eggs'), findsOneWidget);
    });

    testWidgets('moves to the Inbox if the list was deleted outside Tick', (
      tester,
    ) async {
      await showHome(tester, const OpenListAction('Tick/Lists/Groceries.md'));
      await runCommand(tester); // now on Groceries
      expect(find.text('eggs'), findsOneWidget);

      await vault.delete('Tick/Lists/Groceries.md');
      await leaveAndReturn(tester);

      expect(find.text('Inbox'), findsOneWidget);
      expect(find.text('"Groceries" was deleted'), findsOneWidget);
      expect(vault.files.containsKey('Tick/Lists/Groceries.md'), isFalse);
    });
  });

  group('while open', () {
    testWidgets('shows changes made to the list outside Tick', (tester) async {
      await showHome(tester, null);
      // the first check notes the file's time
      await tester.pump(const Duration(seconds: 2));

      await vault.write(
        'Tick/Lists/Inbox.md',
        '- [ ] milk ^m\n- [ ] eggs ^e\n',
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('eggs'), findsOneWidget);
    });

    testWidgets('moves to the Inbox if the list is deleted outside Tick', (
      tester,
    ) async {
      await showHome(tester, const OpenListAction('Tick/Lists/Groceries.md'));
      await runCommand(tester); // now on Groceries
      await tester.pump(const Duration(seconds: 2));

      await vault.delete('Tick/Lists/Groceries.md');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('"Groceries" was deleted'), findsOneWidget);
    });

    testWidgets('stops checking in the background', (tester) async {
      await showHome(tester, null);
      await tester.pump(const Duration(seconds: 2));
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }

      await vault.write(
        'Tick/Lists/Inbox.md',
        '- [ ] milk ^m\n- [ ] eggs ^e\n',
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.text('eggs'), findsNothing); // until it comes back
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('eggs'), findsOneWidget);
    });
  });

  group('hiding done items', () {
    Future<void> switchTo(WidgetTester tester, String list) async {
      await tester.tap(find.byTooltip('Lists'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(list).last);
      await tester.pumpAndSettle();
    }

    testWidgets('an item ticked off stays until you leave the list', (
      tester,
    ) async {
      await showHome(tester, null);
      await ListsRepository(vault).setHideDone(ListRef.inbox.path, true);
      await leaveAndReturn(tester); // picks up the change

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('milk'), findsOneWidget);

      await switchTo(tester, 'Groceries');
      await switchTo(tester, 'Inbox');
      expect(find.text('milk'), findsNothing);
      expect(find.text('All done'), findsOneWidget);
    });

    testWidgets('turning it on in settings hides items done before', (
      tester,
    ) async {
      await showHome(tester, null);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await switchTo(tester, 'Groceries');
      await switchTo(tester, 'Inbox');
      expect(find.text('milk'), findsOneWidget); // done, showing all

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hide done items'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('Hide done items'))).pop();
      await tester.pumpAndSettle();

      expect(find.text('milk'), findsNothing);
      expect(
        vault.files['Tick/Lists/Inbox.md'],
        startsWith('---\ntick-hide-done: true\n---\n'),
      );
    });
  });

  group('lists button', () {
    testWidgets('tapping it opens the list picker', (tester) async {
      await showHome(tester, null);
      await tester.tap(find.byTooltip('Lists'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Groceries'));
      await tester.pumpAndSettle();
      expect(find.text('eggs'), findsOneWidget); // now on Groceries
    });

    testWidgets('dragging onto it and letting go opens the list picker', (
      tester,
    ) async {
      await showHome(tester, null);
      final pad = find.byType(CommandPad);
      final layout = PadLayout(tester.getSize(pad));
      Offset at(Offset point) => tester.getTopLeft(pad) + point;

      final gesture = await tester.startGesture(at(layout.home));
      final target = layout.centerOf(PadLayout.pickListCell);
      for (var step = 1; step <= 10; step++) {
        await gesture.moveTo(at(Offset.lerp(layout.home, target, step / 10)!));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(milliseconds: 200)); // hold
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('Groceries'), findsOneWidget); // in the picker
      expect(find.byType(TextField), findsOneWidget); // its search field
    });
  });

  group('settings button', () {
    /// Drags the button onto settings, rests there for [rest], and lets go.
    Future<void> dragToSettings(WidgetTester tester, Duration rest) async {
      final pad = find.byType(CommandPad);
      final layout = PadLayout(tester.getSize(pad));
      Offset at(Offset point) => tester.getTopLeft(pad) + point;

      final gesture = await tester.startGesture(at(layout.home));
      final target = layout.centerOf(PadLayout.settingsCell);
      for (var step = 1; step <= 10; step++) {
        await gesture.moveTo(at(Offset.lerp(layout.home, target, step / 10)!));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(rest);
      await gesture.up();
      await tester.pumpAndSettle();
    }

    /// The tab settings opened on.
    int tab(WidgetTester tester) =>
        tester.widget<TabBar>(find.byType(TabBar)).controller!.index;

    testWidgets('tapping it opens the list\'s settings', (tester) async {
      await showHome(tester, null);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(tab(tester), SettingsTab.list.index);
    });

    testWidgets('letting go on it opens the list\'s settings', (tester) async {
      await showHome(tester, null);
      await dragToSettings(tester, const Duration(milliseconds: 200));
      expect(tab(tester), SettingsTab.list.index);
    });

    testWidgets('holding on it opens the app\'s settings', (tester) async {
      await showHome(tester, null);
      final hold = device.state.button.hold;
      await dragToSettings(tester, hold + const Duration(milliseconds: 50));
      expect(tab(tester), SettingsTab.app.index);
      expect(find.text('Switch vault'), findsOneWidget);
    });
  });

  testWidgets(
    'tapping an item found by search opens its details',
    // search has no way in from the pad for now; bring this back once it
    // has a new place
    skip: true,
    (tester) async {
      await showHome(tester, const OpenListAction('Tick/Lists/Inbox.md'));
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'egg');
      await tester.pump();
      // the result, not the Inbox's rows behind the sheet
      await tester.tap(find.text('eggs', findRichText: true));
      await tester.pumpAndSettle();

      expect(find.text('In Groceries · Open'), findsOneWidget); // its sheet
      expect(find.text('Delete'), findsOneWidget);

      // deleting from there works on the list it came from
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(vault.files['Tick/Lists/Groceries.md'], isNot(contains('eggs')));
      expect(find.text('Groceries'), findsOneWidget); // now on Groceries
    },
  );
}
