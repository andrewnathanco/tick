import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/home_screen.dart';
import 'package:tick/screens/home/widgets/command_pad.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

void main() {
  late InMemoryVaultRepository vault;

  /// The home screen on the Inbox, with one command on dot 10 that does
  /// [action] (none if null, as if saved before actions existed).
  Future<void> showHome(WidgetTester tester, CommandAction? action) async {
    vault = InMemoryVaultRepository({
      'Inbox.md': '- [ ] milk\n',
      'Lists/Groceries.md': '- [ ] eggs\n',
    });
    final settings = VaultSettingsCubit(VaultSettingsRepository(vault));
    final commands = CommandsCubit(CommandsRepository(vault));
    addTearDown(settings.close);
    addTearDown(commands.close);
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
        value: ListsRepository(vault),
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: settings),
            BlocProvider.value(value: commands),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Drags the button onto dot 10 and holds until the chain locks in.
  Future<void> runCommand(WidgetTester tester) async {
    final pad = find.byType(CommandPad);
    final layout = PadLayout(tester.getSize(pad));
    Offset at(Offset point) => tester.getTopLeft(pad) + point;

    final gesture = await tester.startGesture(at(layout.home));
    for (var step = 1; step <= 10; step++) {
      final point = Offset.lerp(layout.home, layout.centerOf(10), step / 10)!;
      await gesture.moveTo(at(point));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 50)); // registers it
    await tester.pump(const Duration(milliseconds: 1100)); // locks it in
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('open list switches to that list', (tester) async {
    await showHome(tester, const OpenListAction('Lists/Groceries.md'));
    expect(find.text('milk'), findsOneWidget);

    await runCommand(tester);

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('eggs'), findsOneWidget);
  });

  testWidgets('add to list captures there without leaving the list', (
    tester,
  ) async {
    await showHome(tester, const AddToListAction('Lists/Groceries.md'));
    await runCommand(tester);
    expect(find.text('Add to Groceries'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'bread');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();

    expect(vault.files['Lists/Groceries.md'], '- [ ] eggs\n- [ ] bread\n');
    await tester.tapAt(const Offset(10, 10)); // close the sheet
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsOneWidget); // still on the Inbox
  });

  testWidgets('a list deleted outside Tick gives a message', (tester) async {
    await showHome(tester, const OpenListAction('Lists/Gone.md'));
    await runCommand(tester);

    expect(find.text('"Gone" no longer exists'), findsOneWidget);
    expect(vault.files.containsKey('Lists/Gone.md'), isFalse);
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

    expect(vault.files['Lists/Books.md'], '');
    expect(find.text('Books'), findsOneWidget); // the title
    expect(find.text('Created "Books"'), findsOneWidget);
  });
}
