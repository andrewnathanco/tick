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

  /// Adds [cell] to the chain. Only dots count, and not the same dot twice
  /// in a row.
  void register(int cell) {
    if (cell < 0 || cell >= PadLayout.dotCount) return;
    if (state.chain.isNotEmpty && state.chain.last == cell) return;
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
