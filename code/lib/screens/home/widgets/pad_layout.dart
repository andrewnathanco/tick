import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Where each cell of the command pad sits, for a given pad size.
///
/// Cells are square and capped at [maxCellSize], so the grid keeps the same
/// shape on every screen (chains are learned as hand movements). The grid is
/// anchored to the bottom center of the available space.
///
/// Rows count from the top (0 to 5), columns from the left (0 to 2). Cells
/// are also numbered with a single index, left to right and top to bottom:
///
///     0   1   2
///     3   4   5
///     6   7   8
///     9  10  11
///    12  13  14
///    15  16  17     undo, home (X), settings
class PadLayout {
  PadLayout(this.size)
    : cellSide = math.min(
        maxCellSize,
        math.min(size.width / columns, size.height / rows),
      );

  static const columns = 3;
  static const rows = 6;
  static const bottomRow = rows - 1;
  static const maxCellSize = 140.0;

  static const cellCount = columns * rows;

  /// Cells 0 to [dotCount] - 1 are dots that can be part of a chain.
  static const dotCount = bottomRow * columns;
  static const undoSearchCell = dotCount;
  static const homeCell = dotCount + 1;
  static const settingsCell = dotCount + 2;

  /// The space available to the pad.
  final Size size;

  /// Width and height of each (square) cell.
  final double cellSide;

  Size get cellSize => Size.square(cellSide);

  Size get gridSize => Size(cellSide * columns, cellSide * rows);

  /// Top-left corner of the grid within the available space.
  Offset get origin =>
      Offset((size.width - gridSize.width) / 2, size.height - gridSize.height);

  Offset cellCenter(int row, int column) =>
      origin + Offset(cellSide * (column + 0.5), cellSide * (row + 0.5));

  /// Whether [a] and [b] are different cells that touch, diagonals included.
  static bool areNeighbors(int a, int b) {
    final rowGap = (a ~/ columns - b ~/ columns).abs();
    final columnGap = (a % columns - b % columns).abs();
    return a != b && rowGap <= 1 && columnGap <= 1;
  }

  Offset centerOf(int cell) => cellCenter(cell ~/ columns, cell % columns);

  /// The button's resting place: the bottom-center cell, over the X.
  Offset get home => centerOf(homeCell);

  /// A point within this distance of a cell's center is on that cell.
  double get hitRadius => cellSide * 0.45;

  /// Once on a cell, the point stays on it until it's this far away, so
  /// resting on an edge doesn't flicker on and off.
  double get exitRadius => hitRadius * 1.05;

  /// The cell under [point], or null if it's in a gap between cells.
  ///
  /// Keeps [current] until the point leaves its slightly larger exit radius.
  int? cellAt(Offset point, {int? current}) {
    if (current != null && (centerOf(current) - point).distance < exitRadius) {
      return current;
    }
    for (var cell = 0; cell < cellCount; cell++) {
      if ((centerOf(cell) - point).distance < hitRadius) return cell;
    }
    return null;
  }
}
