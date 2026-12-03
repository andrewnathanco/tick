import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

part 'chain_state.dart';

/// Tracks the cell under the button and the chain of dots registered so far.
class ChainCubit extends Cubit<ChainState> {
  ChainCubit() : super(const ChainState());

  /// The button moved onto [cell], or off every cell when null.
  void enter(int? cell) {
    if (cell == state.currentCell) return;
    emit(ChainState(chain: state.chain, currentCell: cell));
  }

  /// The cell before the last registered dot: moving back onto it undoes
  /// that dot. For a one-dot chain it's the button's home. Null when the
  /// chain is empty.
  int? get previousCell {
    final chain = state.chain;
    if (chain.isEmpty) return null;
    if (chain.length == 1) return PadLayout.homeCell;
    return chain[chain.length - 2];
  }

  /// Whether [cell] can be registered next: a dot that neighbors the last
  /// registered dot (diagonals included), or, for the first dot, one that
  /// neighbors the button's home. The previous dot is excluded, since going
  /// back to it is undo.
  bool canRegister(int cell) {
    if (cell < 0 || cell >= PadLayout.dotCount) return false;
    if (cell == previousCell) return false;
    final from = state.chain.isEmpty ? PadLayout.homeCell : state.chain.last;
    return PadLayout.areNeighbors(from, cell);
  }

  /// Adds [cell] to the chain, if [canRegister] allows it.
  void register(int cell) {
    if (!canRegister(cell)) return;
    emit(
      ChainState(chain: [...state.chain, cell], currentCell: state.currentCell),
    );
  }

  /// Removes the last registered dot.
  void undo() {
    if (state.chain.isEmpty) return;
    emit(
      ChainState(
        chain: state.chain.sublist(0, state.chain.length - 1),
        currentCell: state.currentCell,
      ),
    );
  }

  void reset() => emit(const ChainState());
}
