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
  );
  const timer = Command(
    id: 'b',
    name: 'Timer',
    chain: [11, 8, 5],
    symbol: IconSymbol('timer'),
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
  {"id": "b", "name": "Timer", "chain": [11, 8, 5], "icon": "timer"}
]}''',
      }),
    );
    expect(await commands.read(), [timer]);
  });

  test('an unknown icon name still loads, with a placeholder', () {
    expect(const IconSymbol('nope').icon, isNotNull);
  });
}
