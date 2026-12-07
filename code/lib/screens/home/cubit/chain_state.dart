part of 'chain_cubit.dart';

class ChainState {
  const ChainState({
    this.chain = const [],
    this.currentCell,
    this.depth = 0,
    this.picks = const [],
  });

  /// Registered dots on the first layer, in order.
  final List<int> chain;

  /// The cell the button is on right now, or null when it's between cells
  /// or not being dragged.
  final int? currentCell;

  /// How many layers have been locked in after the chain. 0 while drawing
  /// it; then the chain is fixed and each layer offers dots to pick.
  final int depth;

  /// The dot picked in each locked layer so far: at most [depth] of them,
  /// the last for the layer showing (until another is picked in it).
  final List<int> picks;

  /// Whether a layer after the chain is showing.
  bool get inLayer => depth > 0;

  /// The dot picked in the layer showing, if any.
  int? get pick => picks.length == depth && inLayer ? picks.last : null;

  PadPath get path => (chain: chain, picks: picks);

  ChainState _with({int? currentCell, int? depth, List<int>? picks}) =>
      ChainState(
        chain: chain,
        currentCell: currentCell ?? this.currentCell,
        depth: depth ?? this.depth,
        picks: picks ?? this.picks,
      );
}
