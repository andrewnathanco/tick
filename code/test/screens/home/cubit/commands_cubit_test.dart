import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';

void main() {
  group('CommandsCubit.find', () {
    const short = Command(
      id: 'short',
      name: 'Short',
      chain: [10, 7],
      symbol: EmojiSymbol('short'),
    );
    const long = Command(
      id: 'long',
      name: 'Long',
      chain: [10, 7, 4],
      symbol: EmojiSymbol('long'),
    );
    const other = Command(
      id: 'other',
      name: 'Other',
      chain: [11, 8],
      symbol: EmojiSymbol('other'),
    );

    late CommandsCubit cubit;
    setUp(
      () => cubit = CommandsCubit(_repository(), const [short, long, other]),
    );
    tearDown(() => cubit.close());

    test('finds the command with exactly that chain', () {
      expect(cubit.find([10, 7]), same(short));
      expect(cubit.find([10, 7, 4]), same(long));
      expect(cubit.find([11, 8]), same(other));
    });

    test('does not match a prefix of a longer chain', () {
      expect(cubit.find([10]), isNull);
    });

    test('does not match a chain longer than any command', () {
      expect(cubit.find([10, 7, 4, 1]), isNull);
    });

    test('does not match the same dots in another order', () {
      expect(cubit.find([7, 10]), isNull);
    });

    test('returns null for an empty chain', () {
      expect(cubit.find([]), isNull);
    });
  });

  group('CommandsCubit hints', () {
    const short = Command(
      id: 'short',
      name: 'Short',
      chain: [10, 7],
      symbol: EmojiSymbol('short'),
    );
    const long = Command(
      id: 'long',
      name: 'Long',
      chain: [10, 7, 4],
      symbol: EmojiSymbol('long'),
    );
    const other = Command(
      id: 'other',
      name: 'Other',
      chain: [11, 8],
      symbol: EmojiSymbol('other'),
    );

    late CommandsCubit cubit;
    setUp(
      () => cubit = CommandsCubit(_repository(), const [long, short, other]),
    );
    tearDown(() => cubit.close());

    test('an empty chain could become any command', () {
      expect(cubit.startingWith([]), [long, short, other]);
      expect(cubit.nextDots([]), {10, 11});
    });

    test('a shared prefix lists the exact match first', () {
      expect(cubit.startingWith([10, 7]), [short, long]);
      expect(cubit.nextDots([10, 7]), {4});
    });

    test('a partial chain lists every command that continues it', () {
      expect(cubit.startingWith([10]), [long, short]);
      expect(cubit.nextDots([10]), {7});
    });

    test('the end of the longest command has no next dots', () {
      expect(cubit.startingWith([10, 7, 4]), [long]);
      expect(cubit.nextDots([10, 7, 4]), isEmpty);
    });

    test('a chain no command starts with has no hints', () {
      expect(cubit.startingWith([9]), isEmpty);
      expect(cubit.nextDots([9]), isEmpty);
    });
  });

  group('CommandsCubit.completions', () {
    const short = Command(
      id: 'short',
      name: 'Short',
      chain: [10, 7],
      symbol: EmojiSymbol('📝'),
    );
    const long = Command(
      id: 'long',
      name: 'Long',
      chain: [10, 7, 4],
      symbol: EmojiSymbol('🚀'),
    );
    const side = Command(
      id: 'side',
      name: 'Side',
      chain: [10, 6],
      symbol: EmojiSymbol('🪝'),
    );

    late CommandsCubit cubit;
    setUp(
      () => cubit = CommandsCubit(_repository(), const [short, long, side]),
    );
    tearDown(() => cubit.close());

    test('maps each completing dot to its command', () {
      expect(cubit.completions([10]), {7: short, 6: side});
    });

    test('only looks one dot ahead', () {
      expect(cubit.completions([10, 7]), {4: long});
    });

    test('is empty when no command is one dot away', () {
      expect(cubit.completions([10, 7, 4]), isEmpty);
      expect(cubit.completions([11]), isEmpty);
    });
  });

  group('saving', () {
    late InMemoryVaultRepository vault;
    late CommandsCubit cubit;

    setUp(() {
      vault = InMemoryVaultRepository();
      cubit = CommandsCubit(CommandsRepository(vault));
    });
    tearDown(() => cubit.close());

    Future<List<Command>> saved() => CommandsRepository(vault).read();

    test('creates a command and saves it', () async {
      final created = await cubit.create(
        name: ' Groceries ',
        chain: [10, 7],
        symbol: const EmojiSymbol('🛒'),
        action: _inbox,
      );

      expect(created.name, 'Groceries');
      expect(cubit.state, [created]);
      expect(await saved(), [created]);
    });

    test('loads what was saved', () async {
      final created = await cubit.create(
        name: 'Timer',
        chain: [11, 8],
        symbol: const IconSymbol('timer'),
        action: _inbox,
      );
      final other = CommandsCubit(CommandsRepository(vault));
      addTearDown(other.close);
      await other.load();

      expect(other.state, [created]);
    });

    test('refuses an empty name or a chain already used', () async {
      await cubit.create(
        name: 'A',
        chain: [10, 7],
        symbol: const EmojiSymbol('a'),
        action: _inbox,
      );
      await expectLater(
        cubit.create(
          name: ' ',
          chain: [9],
          symbol: const EmojiSymbol('b'),
          action: _inbox,
        ),
        throwsArgumentError,
      );
      await expectLater(
        cubit.create(
          name: 'B',
          chain: [10, 7],
          symbol: const EmojiSymbol('b'),
          action: _inbox,
        ),
        throwsArgumentError,
      );
      expect(cubit.state, hasLength(1));
    });

    test('updates a command, which may keep its own chain', () async {
      final created = await cubit.create(
        name: 'A',
        chain: [10, 7],
        symbol: const EmojiSymbol('a'),
        action: _inbox,
      );
      final renamed = created.copyWith(name: 'B');
      await cubit.update(renamed);

      expect(cubit.state, [renamed]);
      expect(await saved(), [renamed]);
    });

    test('deletes and restores a command in its place', () async {
      final a = await cubit.create(
        name: 'A',
        chain: [10],
        symbol: const EmojiSymbol('a'),
        action: _inbox,
      );
      final b = await cubit.create(
        name: 'B',
        chain: [9],
        symbol: const EmojiSymbol('b'),
        action: _inbox,
      );
      final index = await cubit.delete(a);
      expect(cubit.state, [b]);

      await cubit.restore(a, index);
      expect(cubit.state, [a, b]);
      expect(await saved(), [a, b]);
    });

    test('describes chain problems', () async {
      final a = await cubit.create(
        name: 'A',
        chain: [10],
        symbol: const EmojiSymbol('a'),
        action: _inbox,
      );
      expect(cubit.chainProblem([]), 'Draw a chain');
      expect(cubit.chainProblem([10]), 'Already used by "A"');
      expect(cubit.chainProblem([10], editing: a), isNull);
      expect(cubit.chainProblem([9]), isNull);
    });
  });

  group('lists', () {
    late CommandsCubit cubit;
    const groceries = 'Tick/Lists/Groceries.md';

    setUp(() => cubit = CommandsCubit(_repository()));
    tearDown(() => cubit.close());

    Future<Command> make(String name, List<int> chain, String list) =>
        cubit.create(
          name: name,
          chain: chain,
          symbol: const EmojiSymbol('x'),
          action: AddToListAction(list),
        );

    test('requires an action', () async {
      await expectLater(
        cubit.create(
          name: 'A',
          chain: [10],
          symbol: const EmojiSymbol('a'),
          action: null,
        ),
        throwsArgumentError,
      );
    });

    test('finds and deletes the commands using a list', () async {
      final a = await make('A', [10], groceries);
      final b = await make('B', [9], 'Tick/Lists/Inbox.md');
      final c = await make('C', [11], groceries);

      expect(cubit.usingList(groceries), [a, c]);
      await cubit.deleteAll(cubit.usingList(groceries));
      expect(cubit.state, [b]);
    });

    test('moves commands to a renamed list', () async {
      final a = await make('A', [10], groceries);
      final b = await make('B', [9], 'Tick/Lists/Inbox.md');
      await cubit.moveList(groceries, 'Tick/Lists/Shopping.md');

      expect(cubit.state, [
        a.copyWith(action: const AddToListAction('Tick/Lists/Shopping.md')),
        b,
      ]);
    });
  });

  group('layers', () {
    const pick = Command(
      id: 'pick',
      name: 'Groceries',
      chain: [10, 7],
      symbol: EmojiSymbol('🛒'),
      action: SelectListAction('Tick/Lists/Groceries.md'),
    );
    const open = Command(
      id: 'open',
      name: 'Open work',
      chain: [11, 8],
      symbol: EmojiSymbol('💼'),
      action: OpenListAction('Tick/Lists/Work.md'),
    );

    late CommandsCubit cubit;
    setUp(() => cubit = CommandsCubit(_repository(), const [pick, open]));
    tearDown(() => cubit.close());

    test('a command that picks a list has a layer of its actions', () {
      expect(cubit.layerAfter((chain: [10, 7], picks: [])), {
        TargetAction.open.defaultDot: (
          icon: TargetAction.open.icon,
          label: 'Open',
        ),
        TargetAction.add.defaultDot: (
          icon: TargetAction.add.icon,
          label: 'Add',
        ),
      });
    });

    test('other commands, and chains without one, have none', () {
      expect(cubit.layerAfter((chain: [11, 8], picks: [])), isNull);
      expect(cubit.layerAfter((chain: [1], picks: [])), isNull);
    });

    test('there\'s no layer after a pick, yet', () {
      expect(
        cubit.layerAfter((
          chain: [10, 7],
          picks: [TargetAction.add.defaultDot],
        )),
        isNull,
      );
    });

    test('works out the action picked on the list', () {
      expect(
        cubit.actionFor((chain: [10, 7], picks: [TargetAction.add.defaultDot])),
        const AddToListAction('Tick/Lists/Groceries.md'),
      );
      expect(
        cubit.actionFor((
          chain: [10, 7],
          picks: [TargetAction.open.defaultDot],
        )),
        const OpenListAction('Tick/Lists/Groceries.md'),
      );
    });

    test('with no pick, the command\'s own action', () {
      expect(
        cubit.actionFor((chain: [10, 7], picks: [])),
        const SelectListAction('Tick/Lists/Groceries.md'),
      );
      expect(
        cubit.actionFor((chain: [11, 8], picks: [])),
        const OpenListAction('Tick/Lists/Work.md'),
      );
    });

    test('nothing for a pick with no action on it', () {
      expect(cubit.actionFor((chain: [10, 7], picks: [0])), isNull);
      expect(cubit.actionFor((chain: [11, 8], picks: [4])), isNull);
    });
  });
}

CommandsRepository _repository() =>
    CommandsRepository(InMemoryVaultRepository());

const _inbox = OpenListAction('Tick/Lists/Inbox.md');
