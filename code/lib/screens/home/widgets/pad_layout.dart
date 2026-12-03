import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Where each cell of the command pad sits, for a given pad size.
///
/// Cells are square and capped at [maxCellSize], so the grid keeps the same
/// shape on every screen (chains are learned as hand movements). The grid is
/// anchored to the bottom center of the available space.
///
/// Rows count from the top (0 to 5), columns from the left (0 to 2).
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

  /// The button's resting place: the bottom-center cell, over the X.
  Offset get home => cellCenter(bottomRow, 1);
}
