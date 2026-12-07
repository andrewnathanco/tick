import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/models/command.dart';

void main() {
  const groceries = Command(
    id: 'a',
    name: 'Groceries',
    chain: [10, 7],
    symbol: EmojiSymbol('🛒'),
    action: OpenListAction('Tick/Lists/Groceries.md'),
  );
  const timer = Command(
    id: 'b',
    name: 'Timer',
    chain: [11, 8, 5],
    symbol: IconSymbol('timer'),
    action: AddToListAction('Tick/Lists/Inbox.md'),
  );

  test('has no commands without a file', () async {
    final commands = CommandsRepository(InMemoryVaultRepository());
    expect(await commands.read(), isEmpty);
  });

  test('saves and reads back emoji and icon commands', () async {
    final vault = InMemoryVaultRepository();
    final commands = CommandsRepository(vault);
    await commands.write([groceries, timer]);

    expect(await commands.read(), [groceries, timer]);
    expect(vault.files[CommandsRepository.path], contains('"emoji": "🛒"'));
    expect(vault.files[CommandsRepository.path], contains('"icon": "timer"'));
  });

  test('ignores a broken file', () async {
    final commands = CommandsRepository(
      InMemoryVaultRepository({CommandsRepository.path: '{oops'}),
    );
    expect(await commands.read(), isEmpty);
  });

  test('skips broken entries and keeps the rest', () async {
    final commands = CommandsRepository(
      InMemoryVaultRepository({
        CommandsRepository.path: '''
{"commands": [
  {"id": "x", "name": "No chain", "emoji": "x"},
  {"id": "y", "name": "No symbol", "chain": [10]},
  {"id": "b", "name": "Timer", "chain": [11, 8, 5], "icon": "timer",
   "action": {"type": "addToList", "list": "Tick/Lists/Inbox.md"}}
]}''',
      }),
    );
    expect(await commands.read(), [timer]);
  });

  test('an unknown icon name still loads, with a placeholder', () {
    expect(const IconSymbol('nope').icon, isNotNull);
  });

  test('loads a command with no or an unknown action, without one', () async {
    final commands = CommandsRepository(
      InMemoryVaultRepository({
        CommandsRepository.path: '''
{"commands": [
  {"id": "a", "name": "Old", "chain": [10], "emoji": "a"},
  {"id": "b", "name": "New", "chain": [9], "emoji": "b",
   "action": {"type": "teleport", "list": "Tick/Lists/Inbox.md"}}
]}''',
      }),
    );
    final loaded = await commands.read();
    expect(loaded.map((command) => command.action), [null, null]);
  });

  test('saves and reads back a create-list action', () async {
    final vault = InMemoryVaultRepository();
    final commands = CommandsRepository(vault);
    const create = Command(
      id: 'c',
      name: 'New list',
      chain: [9],
      symbol: IconSymbol('list'),
      action: CreateListAction(),
    );
    await commands.write([create]);

    expect(await commands.read(), [create]);
    expect(vault.files[CommandsRepository.path], contains('"createList"'));
  });

  test('saves and reads back a command that picks a list', () async {
    final vault = InMemoryVaultRepository();
    final commands = CommandsRepository(vault);
    const pick = Command(
      id: 'p',
      name: 'Groceries',
      chain: [10, 7],
      symbol: EmojiSymbol('🛒'),
      action: SelectListAction('Tick/Lists/Groceries.md'),
    );
    await commands.write([pick]);

    expect(await commands.read(), [pick]);
    expect(
      vault.files[CommandsRepository.path],
      contains('"type": "selectList"'),
    );
  });
}
