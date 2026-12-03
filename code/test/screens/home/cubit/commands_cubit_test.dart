import 'package:flutter_test/flutter_test.dart';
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
    setUp(() => cubit = CommandsCubit(const [short, long, other]));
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
    setUp(() => cubit = CommandsCubit(const [long, short, other]));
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

  test('starts with the sample commands by default', () {
    final cubit = CommandsCubit();
    expect(cubit.state, sampleCommands);
    cubit.close();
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
    setUp(() => cubit = CommandsCubit(const [short, long, side]));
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
}
