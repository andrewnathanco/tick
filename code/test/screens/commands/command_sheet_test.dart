import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/commands/command_sheet.dart';
import 'package:tick/screens/commands/record_chain_screen.dart';
import 'package:tick/screens/commands/widgets/chain_preview.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/widgets/command_pad.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

import '../../helpers/fake_device_settings.dart';

void main() {
  late CommandsCubit commands;
  Command? result;

  // created inside each test, so saves run on its simulated clock
  Future<void> openSheet(
    WidgetTester tester, {
    Command? command,
    List<int> chain = const [],
    String groceries = '',
  }) async {
    final vault = InMemoryVaultRepository({
      'Tick/Lists/Groceries.md': groceries,
    });
    commands = CommandsCubit(CommandsRepository(vault));
    addTearDown(commands.close);
    if (command != null) {
      await commands.create(
        name: command.name,
        chain: command.chain,
        symbol: command.symbol,
        action: command.action ?? const OpenListAction('Tick/Lists/Inbox.md'),
      );
      command = commands.state.single;
    }
    result = null;

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      RepositoryProvider.value(
        value: ListsRepository(vault),
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: commands),
            BlocProvider.value(value: fakeDeviceSettings()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async => result = await showCommandSheet(
                    context,
                    command: command,
                    chain: chain,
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

  /// Picks "Open a list" with [list] as the command's action.
  Future<void> pickOpenList(WidgetTester tester, String list) async {
    await tester.tap(find.text('Choose an action'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open a list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(list));
    await tester.pumpAndSettle();
  }

  FilledButton button(WidgetTester tester, String label) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, label));

  testWidgets('creates a command for a chain drawn on the pad', (tester) async {
    await openSheet(tester, chain: [10, 7]);
    expect(find.text('New command'), findsOneWidget);
    expect(button(tester, 'Create command').onPressed, isNull); // no name

    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Notes');
    await tester.pump();
    await tester.tap(find.text('Emoji'));
    await tester.pump();
    await tester.tap(find.text('📝'));
    await tester.pump();
    expect(button(tester, 'Create command').onPressed, isNull); // no action

    await pickOpenList(tester, 'Groceries');
    expect(find.text('Open Groceries'), findsOneWidget);
    await tester.tap(find.text('Create command'));
    await tester.pumpAndSettle();

    expect(commands.state.single.name, 'Notes');
    expect(
      commands.state.single.action,
      const OpenListAction('Tick/Lists/Groceries.md'),
    );
    expect(commands.state.single.chain, [10, 7]);
    expect(commands.state.single.symbol, const EmojiSymbol('📝'));
    expect(result?.name, 'Notes');
  });

  group('a new command\'s symbol', () {
    Future<AppSymbol> createFor(WidgetTester tester) async {
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Shop');
      await pickOpenList(tester, 'Groceries');
      await tester.tap(find.text('Create command'));
      await tester.pumpAndSettle();
      return commands.state.single.symbol;
    }

    testWidgets('starts as its list\'s icon', (tester) async {
      await openSheet(
        tester,
        chain: [10, 7],
        groceries: '---\ntick-icon: "🛒"\n---\n',
      );
      expect(await createFor(tester), const EmojiSymbol('🛒'));
    });

    testWidgets('or the list\'s default icon', (tester) async {
      await openSheet(tester, chain: [10, 7]);
      expect(await createFor(tester), const IconSymbol('list'));
    });

    testWidgets('stays as picked once one is picked', (tester) async {
      await openSheet(
        tester,
        chain: [10, 7],
        groceries: '---\ntick-icon: "🛒"\n---\n',
      );
      await tester.tap(find.text('Emoji'));
      await tester.pump();
      await tester.tap(find.text('📝'));
      await tester.pump();
      expect(await createFor(tester), const EmojiSymbol('📝'));
    });

    testWidgets('an edited command keeps its own', (tester) async {
      await openSheet(
        tester,
        command: const Command(
          id: 'x',
          name: 'Shop',
          chain: [10, 7],
          symbol: EmojiSymbol('⭐'),
        ),
        groceries: '---\ntick-icon: "🛒"\n---\n',
      );
      await tester.tap(find.text('Open Inbox'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open a list'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Groceries'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(commands.state.single.symbol, const EmojiSymbol('⭐'));
    });
  });

  testWidgets('records a chain on the pad', (tester) async {
    await openSheet(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Up');
    await tester.pump();
    expect(find.text('No chain yet. Record one on the pad.'), findsOneWidget);
    expect(button(tester, 'Create command').onPressed, isNull); // no chain

    await tester.tap(find.text('Record command'));
    await tester.pumpAndSettle();
    expect(find.byType(RecordChainScreen), findsOneWidget);

    // drag from the button up through cell 10, then 7, and hold there
    final pad = find.byType(CommandPad);
    final layout = PadLayout(tester.getSize(pad));
    Offset at(Offset point) => tester.getTopLeft(pad) + point;

    final gesture = await tester.startGesture(at(layout.home));
    var from = layout.home;
    for (final cell in [10, 7]) {
      // in small steps, like a finger
      final to = layout.centerOf(cell);
      for (var step = 1; step <= 10; step++) {
        await gesture.moveTo(at(Offset.lerp(from, to, step / 10)!));
        await tester.pump(const Duration(milliseconds: 16));
      }
      from = to;
      await tester.pump(const Duration(milliseconds: 50)); // registers it
    }
    await tester.pump(const Duration(milliseconds: 1100)); // locks it in
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byType(RecordChainScreen), findsNothing);
    expect(find.byType(ChainPreview), findsOneWidget);
    expect(find.text('Up'), findsOneWidget); // the name is kept

    await pickOpenList(tester, 'Inbox');
    await tester.tap(find.text('Create command'));
    await tester.pumpAndSettle();
    expect(commands.state.single.chain, [10, 7]);
  });

  testWidgets('closing the recorder keeps the chain', (tester) async {
    await openSheet(tester, chain: [10, 7]);
    await tester.tap(find.text('Record command'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(ChainPreview), findsOneWidget);
    expect(button(tester, 'Create command').onPressed, isNull); // no name yet
  });

  testWidgets('edits a command', (tester) async {
    await openSheet(
      tester,
      command: const Command(
        id: '',
        name: 'Old',
        chain: [10],
        symbol: EmojiSymbol('📝'),
      ),
    );
    expect(find.text('Edit command'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'New');
    await tester.pump();
    await tester.tap(find.text('Icon'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.timer_outlined));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(commands.state.single.name, 'New');
    expect(commands.state.single.symbol, const IconSymbol('timer'));
  });

  testWidgets('deletes a command, and Undo brings it back', (tester) async {
    await openSheet(
      tester,
      command: const Command(
        id: '',
        name: 'Gone',
        chain: [10],
        symbol: EmojiSymbol('📝'),
      ),
    );
    await tester.tap(find.text('Delete command'));
    await tester.pumpAndSettle();

    expect(commands.state, isEmpty);
    expect(find.text('Deleted "Gone"'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(commands.state.single.name, 'Gone');
  });

  testWidgets('changes the action to adding to a list', (tester) async {
    await openSheet(
      tester,
      command: const Command(
        id: '',
        name: 'Idea',
        chain: [10],
        symbol: EmojiSymbol('💡'),
      ),
    );
    expect(find.text('Open Inbox'), findsOneWidget);

    await tester.tap(find.text('Open Inbox'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to a list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groceries'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      commands.state.single.action,
      const AddToListAction('Tick/Lists/Groceries.md'),
    );
  });

  testWidgets('picks the create-list action, which needs no list', (
    tester,
  ) async {
    await openSheet(tester, chain: [10]);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'New');
    await tester.pump();
    await tester.tap(find.text('Choose an action'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a new list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create command'));
    await tester.pumpAndSettle();

    expect(commands.state.single.action, const CreateListAction());
  });
}
