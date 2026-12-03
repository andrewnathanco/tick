import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/home/widgets/gesture_fab.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

/// Draws the command pad's cells: 15 chain dots, then undo, X and settings.
class CommandGrid extends StatelessWidget {
  const CommandGrid({
    super.key,
    required this.layout,
    required this.onSettings,
    required this.revealed,
  });

  final PadLayout layout;
  final VoidCallback onSettings;

  /// Whether the button is being dragged. Everything but settings is hidden
  /// until then.
  final bool revealed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Stack(
      children: [
        for (var row = 0; row < PadLayout.bottomRow; row++)
          for (var column = 0; column < PadLayout.columns; column++)
            _cell(
              row,
              column,
              _fade(
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),

        // undo: dimmed until there are dots to remove
        _cell(
          PadLayout.bottomRow,
          0,
          _fade(
            Icon(Icons.undo, color: colors.onSurface.withValues(alpha: 0.3)),
          ),
        ),

        // cancel: hidden under the button until it's dragged away
        _cell(
          PadLayout.bottomRow,
          1,
          _fade(
            Container(
              width: GestureFab.size,
              height: GestureFab.size,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.close, color: colors.onSurfaceVariant),
            ),
          ),
        ),

        // settings stays visible at rest
        _cell(
          PadLayout.bottomRow,
          2,
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: onSettings,
          ),
        ),
      ],
    );
  }

  Widget _fade(Widget child) => AnimatedOpacity(
    opacity: revealed ? 1 : 0,
    duration: const Duration(milliseconds: 150),
    child: child,
  );

  Widget _cell(int row, int column, Widget child) {
    final center = layout.cellCenter(row, column);
    final cell = layout.cellSize;
    return Positioned(
      left: center.dx - cell.width / 2,
      top: center.dy - cell.height / 2,
      width: cell.width,
      height: cell.height,
      child: Center(child: child),
    );
  }
}
