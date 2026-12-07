import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Where each cell of the command pad sits, for a given pad size.
///
/// Cells are square and capped at [maxCellSize], so the grid keeps the same
/// shape on every screen (chains are learned as hand movements). The grid is
/// anchored to the bottom center of the available space.
///
/// Rows count from the top, columns from the left (0 to 2). Cells are also
/// numbered with a single index, left to right and top to bottom. With 5 rows:
///
///     0   1   2
///     3   4   5
///     6   7   8
///     9  10  11
///    12  13  14     lists, home (X), settings
///
/// The cells are of two kinds. **Command dots** (0 to 11) make chains:
/// rest to select, hold for the layer, hold longer to edit, let go to
/// trigger. **System buttons** ([SystemButton]) do something in the app:
/// a quick press, or a hold. The X sits between them and cancels. How long
/// each takes is the pad feel (`PadFeel`).
class PadLayout {
  PadLayout(this.size)
    : cellSide = math.min(
        maxCellSize,
        math.min(size.width / columns, size.height / rows),
      );

  static const columns = 3;
  static const rows = 5;
  static const bottomRow = rows - 1;
  static const maxCellSize = 140.0;

  static const cellCount = columns * rows;

  /// Cells 0 to [dotCount] - 1 are dots that can be part of a chain.
  static const dotCount = bottomRow * columns;
  static const pickListCell = dotCount;
  static const homeCell = dotCount + 1;
  static const settingsCell = dotCount + 2;

  /// Whether [cell] is a command dot (part of a chain).
  static bool isDot(int cell) => cell >= 0 && cell < dotCount;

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

/// The buttons on the pad's bottom row, either side of the X. Unlike
/// command dots they're never part of a chain: each has a quick action and
/// a hold action (see `ButtonFeel`), and reaching one drops any chain.
enum SystemButton {
  lists(PadLayout.pickListCell),
  settings(PadLayout.settingsCell);

  const SystemButton(this.cell);

  /// Where it sits on the pad.
  final int cell;

  /// The button on [cell], if there is one.
  static SystemButton? at(int? cell) {
    for (final button in values) {
      if (button.cell == cell) return button;
    }
    return null;
  }
}

/// How a system button was pressed.
enum ButtonPress {
  /// Let go on after a short rest, or tapped.
  quick,

  /// Held on for the medium hold.
  hold,
}
