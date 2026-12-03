import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/screens/home/cubit/chain_cubit.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

// Cell numbers, for reference:
//
//    0   1   2
//    3   4   5
//    6   7   8
//    9  10  11
//   12  13  14
//   15  16  17     undo/search, home (X), settings

/// Matches a [ChainState] with the given chain and current cell.
Matcher isState({List<int> chain = const [], int? currentCell}) =>
    isA<ChainState>()
        .having((s) => s.chain, 'chain', chain)
        .having((s) => s.currentCell, 'currentCell', currentCell);

void main() {
  group('PadLayout.areNeighbors', () {
    test('accepts straight and diagonal neighbors', () {
      for (final cell in [0, 1, 2, 3, 5, 6, 7, 8]) {
        expect(PadLayout.areNeighbors(4, cell), isTrue, reason: '4 and $cell');
      }
    });

    test('rejects a cell and itself', () {
      expect(PadLayout.areNeighbors(4, 4), isFalse);
    });

    test('rejects cells two apart', () {
      expect(PadLayout.areNeighbors(1, 7), isFalse);
      expect(PadLayout.areNeighbors(3, 5), isFalse);
    });

    test('does not wrap around rows', () {
      expect(PadLayout.areNeighbors(2, 3), isFalse);
      expect(PadLayout.areNeighbors(5, 6), isFalse);
    });
  });

  group('ChainCubit', () {
    test('starts with an empty chain and no current cell', () {
      final cubit = ChainCubit();
      expect(cubit.state, isState());
      cubit.close();
    });

    group('enter', () {
      blocTest<ChainCubit, ChainState>(
        'sets the current cell',
        build: ChainCubit.new,
        act: (cubit) => cubit.enter(4),
        expect: () => [isState(currentCell: 4)],
      );

      blocTest<ChainCubit, ChainState>(
        'does nothing when entering the same cell again',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..enter(4)
          ..enter(4),
        expect: () => [isState(currentCell: 4)],
      );

      blocTest<ChainCubit, ChainState>(
        'clears the current cell when entering null',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..enter(4)
          ..enter(null),
        expect: () => [isState(currentCell: 4), isState()],
      );

      blocTest<ChainCubit, ChainState>(
        'keeps the chain',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(13)
          ..enter(4),
        expect: () => [
          isState(chain: [13]),
          isState(chain: [13], currentCell: 4),
        ],
      );
    });

    group('canRegister', () {
      test('allows only the dots next to the button as the first dot', () {
        final cubit = ChainCubit();
        for (var cell = 0; cell < PadLayout.cellCount; cell++) {
          expect(
            cubit.canRegister(cell),
            [12, 13, 14].contains(cell),
            reason: 'cell $cell',
          );
        }
        cubit.close();
      });

      test('then allows only neighbors of the last dot', () {
        final cubit = ChainCubit()..register(13);
        for (var cell = 0; cell < PadLayout.cellCount; cell++) {
          expect(
            cubit.canRegister(cell),
            [9, 10, 11, 12, 14].contains(cell),
            reason: 'cell $cell',
          );
        }
        cubit.close();
      });
    });

    group('register', () {
      blocTest<ChainCubit, ChainState>(
        'adds neighboring dots in order',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(13)
          ..register(10)
          ..register(6),
        expect: () => [
          isState(chain: [13]),
          isState(chain: [13, 10]),
          isState(chain: [13, 10, 6]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores a first dot that is not next to the button',
        build: ChainCubit.new,
        act: (cubit) => cubit.register(4),
        expect: () => <ChainState>[],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores a dot that is not next to the last one',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(13)
          ..register(4),
        expect: () => [
          isState(chain: [13]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores the same dot twice in a row',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(13)
          ..register(13),
        expect: () => [
          isState(chain: [13]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'allows going back to the previous dot',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(13)
          ..register(10)
          ..register(13),
        expect: () => [
          isState(chain: [13]),
          isState(chain: [13, 10]),
          isState(chain: [13, 10, 13]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores the bottom row',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(PadLayout.undoSearchCell)
          ..register(PadLayout.homeCell)
          ..register(PadLayout.settingsCell),
        expect: () => <ChainState>[],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores cells outside the grid',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(-1)
          ..register(PadLayout.cellCount),
        expect: () => <ChainState>[],
      );

      blocTest<ChainCubit, ChainState>(
        'keeps the current cell',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..enter(13)
          ..register(13),
        expect: () => [
          isState(currentCell: 13),
          isState(chain: [13], currentCell: 13),
        ],
      );
    });

    group('undo', () {
      blocTest<ChainCubit, ChainState>(
        'removes the last dot',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(13)
          ..register(10)
          ..undo(),
        expect: () => [
          isState(chain: [13]),
          isState(chain: [13, 10]),
          isState(chain: [13]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'does nothing when the chain is empty',
        build: ChainCubit.new,
        act: (cubit) => cubit.undo(),
        expect: () => <ChainState>[],
      );

      blocTest<ChainCubit, ChainState>(
        'makes the new last dot the one to continue from',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(13)
          ..register(10)
          ..undo()
          ..register(12),
        expect: () => [
          isState(chain: [13]),
          isState(chain: [13, 10]),
          isState(chain: [13]),
          isState(chain: [13, 12]),
        ],
      );
    });

    blocTest<ChainCubit, ChainState>(
      'reset clears the chain and current cell',
      build: ChainCubit.new,
      act: (cubit) => cubit
        ..enter(13)
        ..register(13)
        ..reset(),
      expect: () => [
        isState(currentCell: 13),
        isState(chain: [13], currentCell: 13),
        isState(),
      ],
    );
  });
}
