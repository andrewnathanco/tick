import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/screens/home/widgets/pad_layer.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

part 'chain_state.dart';

/// Tracks the cell under the button, the chain of dots registered so far,
/// and the layers locked in after it with the dot picked in each.
class ChainCubit extends Cubit<ChainState> {
  ChainCubit() : super(const ChainState());

  /// The button moved onto [cell], or off every cell when null.
  void enter(int? cell) {
    if (cell == state.currentCell) return;
    emit(
      ChainState(
        chain: state.chain,
        currentCell: cell,
        depth: state.depth,
        picks: state.picks,
      ),
    );
  }

  /// Locks in the next layer: the chain (and any picks) can't change from
  /// here, and the layer's dots can be picked.
  void lockLayer() {
    if (state.chain.isEmpty || state.picks.length < state.depth) return;
    emit(state._with(depth: state.depth + 1));
  }

  /// Picks [cell] in the layer showing, replacing any dot picked in it.
  void pick(int cell) {
    if (!state.inLayer) return;
    final before = state.picks.take(state.depth - 1);
    emit(state._with(picks: [...before, cell]));
  }

  /// The cell before the last registered dot: moving back onto it undoes
  /// that dot. For a one-dot chain it's the button's home. Null when the
  /// chain is empty, or a layer is locked in.
  int? get previousCell {
    final chain = state.chain;
    if (chain.isEmpty || state.inLayer) return null;
    if (chain.length == 1) return PadLayout.homeCell;
    return chain[chain.length - 2];
  }

  /// Whether [cell] can be registered next: a dot that neighbors the last
  /// registered dot (diagonals included), or, for the first dot, one that
  /// neighbors the button's home. The previous dot is excluded, since going
  /// back to it is undo. Nothing can, once a layer is locked in.
  bool canRegister(int cell) => !state.inLayer && canFollow(state.chain, cell);

  /// The rule behind [canRegister], for any [chain]; the command editor
  /// draws chains with it too.
  static bool canFollow(List<int> chain, int cell) {
    if (cell < 0 || cell >= PadLayout.dotCount) return false;
    final previous = switch (chain.length) {
      0 => null,
      1 => PadLayout.homeCell,
      _ => chain[chain.length - 2],
    };
    if (cell == previous) return false;
    final from = chain.isEmpty ? PadLayout.homeCell : chain.last;
    return PadLayout.areNeighbors(from, cell);
  }

  /// Adds [cell] to the chain, if [canRegister] allows it.
  void register(int cell) {
    if (!canRegister(cell)) return;
    emit(
      ChainState(chain: [...state.chain, cell], currentCell: state.currentCell),
    );
  }

  /// Removes the last registered dot. Not once a layer is locked in.
  void undo() {
    if (state.chain.isEmpty || state.inLayer) return;
    emit(
      ChainState(
        chain: state.chain.sublist(0, state.chain.length - 1),
        currentCell: state.currentCell,
      ),
    );
  }

  void reset() => emit(const ChainState());
}
