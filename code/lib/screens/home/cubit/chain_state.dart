part of 'chain_cubit.dart';

class ChainState {
  const ChainState({this.chain = const [], this.currentCell});

  /// Registered dots, in order.
  final List<int> chain;

  /// The cell the button is on right now, or null when it's between cells
  /// or not being dragged.
  final int? currentCell;
}
