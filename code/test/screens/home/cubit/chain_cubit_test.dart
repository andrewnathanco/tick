import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/screens/home/cubit/chain_cubit.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

// Cells are named by position rather than number, so these tests keep working
// if the grid's row count changes.

/// The cell at [row], [column].
int at(int row, int column) => row * PadLayout.columns + column;

/// The row of dots just above the button.
const nearRow = PadLayout.bottomRow - 1;

// dots in the row next to the button
final nearLeft = at(nearRow, 0);
final near = at(nearRow, 1); // directly above the button
final nearRight = at(nearRow, 2);

// dots one row further up
final midLeft = at(nearRow - 1, 0);
final mid = at(nearRow - 1, 1);
final midRight = at(nearRow - 1, 2);

// a dot two rows up from the button's row of dots
final far = at(nearRow - 2, 0);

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
          ..register(near)
          ..enter(4),
        expect: () => [
          isState(chain: [near]),
          isState(chain: [near], currentCell: 4),
        ],
      );
    });

    group('previousCell', () {
      test('is null for an empty chain', () {
        final cubit = ChainCubit();
        expect(cubit.previousCell, isNull);
        cubit.close();
      });

      test('is the button home for a one-dot chain', () {
        final cubit = ChainCubit()..register(near);
        expect(cubit.previousCell, PadLayout.homeCell);
        cubit.close();
      });

      test('is the dot before the last one', () {
        final cubit = ChainCubit()
          ..register(near)
          ..register(mid)
          ..register(far);
        expect(cubit.previousCell, mid);
        cubit.close();
      });
    });

    group('canRegister', () {
      test('allows only the dots next to the button as the first dot', () {
        final cubit = ChainCubit();
        for (var cell = 0; cell < PadLayout.cellCount; cell++) {
          expect(
            cubit.canRegister(cell),
            [nearLeft, near, nearRight].contains(cell),
            reason: 'cell $cell',
          );
        }
        cubit.close();
      });

      test('then allows only neighbors of the last dot', () {
        final cubit = ChainCubit()..register(near);
        for (var cell = 0; cell < PadLayout.cellCount; cell++) {
          expect(
            cubit.canRegister(cell),
            [midLeft, mid, midRight, nearLeft, nearRight].contains(cell),
            reason: 'cell $cell',
          );
        }
        cubit.close();
      });

      test('excludes the previous dot', () {
        final cubit = ChainCubit()
          ..register(near)
          ..register(mid);
        expect(cubit.canRegister(near), isFalse);
        expect(cubit.canRegister(far), isTrue);
        cubit.close();
      });
    });

    group('register', () {
      blocTest<ChainCubit, ChainState>(
        'adds neighboring dots in order',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(near)
          ..register(mid)
          ..register(far),
        expect: () => [
          isState(chain: [near]),
          isState(chain: [near, mid]),
          isState(chain: [near, mid, far]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores a first dot that is not next to the button',
        build: ChainCubit.new,
        act: (cubit) => cubit.register(far),
        expect: () => <ChainState>[],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores a dot that is not next to the last one',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(near)
          ..register(far),
        expect: () => [
          isState(chain: [near]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores the same dot twice in a row',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(near)
          ..register(near),
        expect: () => [
          isState(chain: [near]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores the previous dot, since going back to it is undo',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(near)
          ..register(mid)
          ..register(near),
        expect: () => [
          isState(chain: [near]),
          isState(chain: [near, mid]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'allows a dot again when it is not the previous one',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(near)
          ..register(mid)
          ..register(midRight)
          ..register(nearRight)
          ..register(near),
        expect: () => [
          isState(chain: [near]),
          isState(chain: [near, mid]),
          isState(chain: [near, mid, midRight]),
          isState(chain: [near, mid, midRight, nearRight]),
          isState(chain: [near, mid, midRight, nearRight, near]),
        ],
      );

      blocTest<ChainCubit, ChainState>(
        'ignores the bottom row',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(PadLayout.pickListCell)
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
          ..enter(near)
          ..register(near),
        expect: () => [
          isState(currentCell: near),
          isState(chain: [near], currentCell: near),
        ],
      );
    });

    group('undo', () {
      blocTest<ChainCubit, ChainState>(
        'removes the last dot',
        build: ChainCubit.new,
        act: (cubit) => cubit
          ..register(near)
          ..register(mid)
          ..undo(),
        expect: () => [
          isState(chain: [near]),
          isState(chain: [near, mid]),
          isState(chain: [near]),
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
          ..register(near)
          ..register(mid)
          ..undo()
          ..register(nearLeft),
        expect: () => [
          isState(chain: [near]),
          isState(chain: [near, mid]),
          isState(chain: [near]),
          isState(chain: [near, nearLeft]),
        ],
      );
    });

    blocTest<ChainCubit, ChainState>(
      'reset clears the chain and current cell',
      build: ChainCubit.new,
      act: (cubit) => cubit
        ..enter(near)
        ..register(near)
        ..reset(),
      expect: () => [
        isState(currentCell: near),
        isState(chain: [near], currentCell: near),
        isState(),
      ],
    );
  });

  group('layers', () {
    test('locking in a layer fixes the chain', () {
      final cubit = ChainCubit()
        ..register(near)
        ..lockLayer();
      addTearDown(cubit.close);

      expect(cubit.state.inLayer, isTrue);
      expect(cubit.state.depth, 1);
      expect(cubit.canRegister(mid), isFalse);
      expect(cubit.previousCell, isNull);
      cubit
        ..register(mid)
        ..undo();
      expect(cubit.state.chain, [near]);
    });

    test('there\'s no layer to lock in without a chain', () {
      final cubit = ChainCubit()..lockLayer();
      addTearDown(cubit.close);
      expect(cubit.state.inLayer, isFalse);
    });

    test('picks a dot in the layer, and picking again replaces it', () {
      final cubit = ChainCubit()
        ..register(near)
        ..lockLayer()
        ..pick(far);
      addTearDown(cubit.close);
      expect(cubit.state.pick, far);
      expect(cubit.state.path.chain, [near]);
      expect(cubit.state.path.picks, [far]);

      cubit.pick(midLeft);
      expect(cubit.state.picks, [midLeft]);
    });

    test('nothing is picked before a layer is locked in', () {
      final cubit = ChainCubit()
        ..register(near)
        ..pick(far);
      addTearDown(cubit.close);
      expect(cubit.state.picks, isEmpty);
    });

    test('a next layer waits for a pick in the one showing', () {
      final cubit = ChainCubit()
        ..register(near)
        ..lockLayer()
        ..lockLayer();
      addTearDown(cubit.close);
      expect(cubit.state.depth, 1);

      cubit
        ..pick(far)
        ..lockLayer()
        ..pick(mid);
      expect(cubit.state.depth, 2);
      expect(cubit.state.picks, [far, mid]);
    });

    test('moving keeps the layer and picks', () {
      final cubit = ChainCubit()
        ..register(near)
        ..lockLayer()
        ..pick(far)
        ..enter(mid);
      addTearDown(cubit.close);
      expect(cubit.state.chain, [near]);
      expect(cubit.state.picks, [far]);
      expect(cubit.state.depth, 1);
    });

    test('reset leaves the layers', () {
      final cubit = ChainCubit()
        ..register(near)
        ..lockLayer()
        ..reset();
      addTearDown(cubit.close);
      expect(cubit.state.inLayer, isFalse);
      expect(cubit.state.picks, isEmpty);
    });
  });
}
