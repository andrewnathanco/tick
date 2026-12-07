import 'package:flutter_test/flutter_test.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/cubit/home_cubit.dart';
import 'package:tick/screens/home/widgets/pad_result.dart';
import 'package:tick/screens/settings/settings_tab.dart';

void main() {
  const groceries = ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries');
  const work = ListRef(path: 'Tick/Lists/Work.md', name: 'Work');

  late InMemoryVaultRepository vault;
  late VaultSettingsCubit settings;
  late CommandsCubit commands;

  /// A home on [defaultList], with a command on chain [1] doing [action].
  Future<HomeCubit> home({
    CommandAction? action,
    bool withCommand = true,
    ListRef defaultList = ListRef.inbox,
  }) async {
    vault = InMemoryVaultRepository({
      'Tick/Lists/Inbox.md': '',
      'Tick/Lists/Groceries.md': '',
      'Tick/Lists/Work.md': '',
    });
    settings = VaultSettingsCubit(VaultSettingsRepository(vault));
    await settings.load();
    await settings.setDefaultList(defaultList);
    commands = CommandsCubit(CommandsRepository(vault));
    if (withCommand) {
      await commands.replaceAll([
        Command(
          id: 'go',
          name: 'Go',
          chain: const [1],
          symbol: const EmojiSymbol('⭐'),
          action: action,
        ),
      ]);
    }
    final cubit = HomeCubit(
      lists: ListsRepository(vault),
      commands: commands,
      settings: settings,
    );
    addTearDown(() async {
      await cubit.close();
      await commands.close();
      await settings.close();
    });
    return cubit;
  }

  test('starts on the default list', () async {
    expect((await home(defaultList: groceries)).state.showing, groceries);
  });

  group('the pad', () {
    test('opens the sheets on the bottom row', () async {
      final cubit = await home();
      await cubit.padResult(
        const ButtonPressed(SystemButton.lists, ButtonPress.quick),
      );
      expect(cubit.state.effect, isA<OpenListPicker>());
      await cubit.padResult(
        const ButtonPressed(SystemButton.lists, ButtonPress.hold),
      );
      expect(cubit.state.effect, isA<OpenListPicker>());
      await cubit.padResult(
        const ButtonPressed(SystemButton.settings, ButtonPress.quick),
      );
      expect(
        cubit.state.effect,
        isA<OpenSettingsSheet>().having((e) => e.tab, 'tab', SettingsTab.list),
      );
      await cubit.padResult(
        const ButtonPressed(SystemButton.settings, ButtonPress.hold),
      );
      expect(
        cubit.state.effect,
        isA<OpenSettingsSheet>().having((e) => e.tab, 'tab', SettingsTab.app),
      );
    });

    test('offers to make a command for a chain with none', () async {
      final cubit = await home();
      await cubit.padResult(const LockedIn([5, 6]));
      expect(
        cubit.state.effect,
        isA<OpenCommandSheet>()
            .having((e) => e.chain, 'chain', [5, 6])
            .having((e) => e.command, 'command', isNull),
      );
    });

    test('opens a command saved before actions, to choose one', () async {
      final cubit = await home();
      await cubit.padResult(const LockedIn([1]));
      expect(
        cubit.state.effect,
        isA<OpenCommandSheet>().having((e) => e.command?.id, 'command', 'go'),
      );
    });
  });

  group('holding on the last dot', () {
    test('edits the command', () async {
      final cubit = await home(action: OpenListAction(groceries.path));
      await cubit.padResult(const EditCommand([1]));
      expect(cubit.state.showing, ListRef.inbox); // didn't run it
      expect(
        cubit.state.effect,
        isA<OpenCommandSheet>().having((e) => e.command?.id, 'command', 'go'),
      );
    });

    test('offers to make one for a chain with none', () async {
      final cubit = await home();
      await cubit.padResult(const EditCommand([5, 6]));
      expect(
        cubit.state.effect,
        isA<OpenCommandSheet>()
            .having((e) => e.chain, 'chain', [5, 6])
            .having((e) => e.command, 'command', isNull),
      );
    });
  });

  group('commands', () {
    test('open list shows it', () async {
      final cubit = await home(action: OpenListAction(groceries.path));
      await cubit.padResult(const LockedIn([1]));
      expect(cubit.state.showing, groceries);
      expect(cubit.state.effect, isNull);
    });

    test('add to list opens capture there, staying put', () async {
      final cubit = await home(action: AddToListAction(groceries.path));
      await cubit.padResult(const LockedIn([1]));
      expect(cubit.state.showing, ListRef.inbox);
      expect(
        cubit.state.effect,
        isA<OpenCapture>().having((e) => e.list, 'list', groceries),
      );
    });

    test('a list deleted elsewhere says so', () async {
      final cubit = await home(action: OpenListAction(groceries.path));
      await vault.delete(groceries.path);
      await cubit.padResult(const LockedIn([1]));
      expect(cubit.state.showing, ListRef.inbox);
      expect(
        cubit.state.effect,
        isA<ShowMessage>().having(
          (e) => e.text,
          'text',
          '"Groceries" no longer exists',
        ),
      );
    });

    test('create list opens the new list sheet, then shows it', () async {
      final cubit = await home(action: const CreateListAction());
      await cubit.padResult(const LockedIn([1]));
      expect(cubit.state.effect, isA<OpenNewList>());

      cubit
        ..effectHandled()
        ..listCreated(work);
      expect(cubit.state.showing, work);
      expect(
        cubit.state.effect,
        isA<ShowMessage>().having((e) => e.text, 'text', 'Created "Work"'),
      );
    });
  });

  group('effects', () {
    test('are cleared once handled', () async {
      final cubit = await home();
      cubit.pickList();
      cubit.effectHandled();
      expect(cubit.state.effect, isNull);
    });

    test('showing another list clears an unhandled one', () async {
      final cubit = await home();
      cubit
        ..pickList()
        ..show(groceries);
      expect(cubit.state.showing, groceries);
      expect(cubit.state.effect, isNull);
    });
  });

  group('the list showing goes', () {
    test('moves to the default list, saying so', () async {
      final cubit = await home(defaultList: groceries);
      cubit.show(work);
      await vault.delete(work.path);
      await cubit.showingGone();

      expect(cubit.state.showing, groceries);
      expect(
        cubit.state.effect,
        isA<ShowMessage>().having((e) => e.text, 'text', '"Work" was deleted'),
      );
    });

    test('to the Inbox when the default was the list that went', () async {
      final cubit = await home(defaultList: groceries);
      await vault.delete(groceries.path);
      await cubit.showingGone();
      expect(cubit.state.showing, ListRef.inbox);
    });

    test('deleted in settings: shows what settings says', () async {
      final cubit = await home(defaultList: groceries);
      cubit.listDeleted((show: ListRef.inbox, message: 'Deleted "Groceries"'));
      expect(cubit.state.showing, ListRef.inbox);
      expect(
        cubit.state.effect,
        isA<ShowMessage>().having((e) => e.text, 'text', 'Deleted "Groceries"'),
      );
    });
  });

  group('picked lists', () {
    const pick = SelectListAction('Tick/Lists/Groceries.md');

    test('letting go without picking an action opens the list', () async {
      final cubit = await home(action: pick);
      await cubit.padResult(const LockedIn([1]));
      expect(cubit.state.showing, groceries);
    });

    test('runs the action picked on the list', () async {
      final cubit = await home(action: pick);
      await cubit.padResult(
        LockedIn([1], picks: [TargetAction.add.defaultDot]),
      );
      expect(
        cubit.state.effect,
        isA<OpenCapture>().having((e) => e.list, 'list', groceries),
      );
      expect(cubit.state.showing, ListRef.inbox); // stays put
    });

    test('a pick with no action on it does nothing', () async {
      final cubit = await home(action: pick);
      await cubit.padResult(const LockedIn([1], picks: [0]));
      expect(cubit.state.effect, isNull);
      expect(cubit.state.showing, ListRef.inbox);
    });

    test('a picked list deleted elsewhere says so', () async {
      final cubit = await home(action: pick);
      await vault.delete('Tick/Lists/Groceries.md');
      await cubit.padResult(
        LockedIn([1], picks: [TargetAction.add.defaultDot]),
      );
      expect(cubit.state.effect, isA<ShowMessage>());
    });
  });
}
