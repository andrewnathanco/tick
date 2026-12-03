import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/home/cubit/chain_cubit.dart';
import 'package:tick/screens/home/widgets/gesture_fab.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

/// Draws the command pad's cells: 15 chain dots, then undo, X and settings.
class CommandGrid extends StatelessWidget {
  const CommandGrid({
    super.key,
    required this.layout,
    required this.onSettings,
    required this.onSearch,
    required this.revealed,
  });

  final PadLayout layout;
  final VoidCallback onSettings;
  final VoidCallback onSearch;

  /// Whether the button is being dragged. Everything but settings is hidden
  /// until then.
  final bool revealed;

  static const _duration = Duration(milliseconds: 150);
  static const closeIconShrink = 25;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return BlocBuilder<ChainCubit, ChainState>(
      buildWhen: (previous, current) =>
          previous.currentCell != current.currentCell,
      builder: (context, state) {
        final current = state.currentCell;

        return Stack(
          children: [
            // the hit box of the cell the button is on
            for (var cell = 0; cell < PadLayout.cellCount; cell++)
              if (cell != PadLayout.homeCell)
                _cell(
                  cell,
                  IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: cell == current ? 1 : 0,
                      duration: _duration,
                      child: Container(
                        width: layout.hitRadius * 2,
                        height: layout.hitRadius * 2,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),

            for (var cell = 0; cell < PadLayout.dotCount; cell++)
              _cell(
                cell,
                _fade(
                  AnimatedContainer(
                    duration: _duration,
                    width: cell == current ? 20 : 12,
                    height: cell == current ? 20 : 12,
                    decoration: BoxDecoration(
                      color: cell == current
                          ? colors.primary
                          : colors.outlineVariant,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),

            // undo stays visible at rest
            _cell(
              PadLayout.undoSearchCell,
              IconButton(
                tooltip: 'Search',
                icon: const Icon(Icons.search),
                color: current == PadLayout.undoSearchCell
                    ? colors.primary
                    : null,
                onPressed: onSettings,
              ),
            ),

            // cancel: hidden under the button until it's dragged away
            _cell(
              PadLayout.homeCell,
              _fade(
                Container(
                  width: GestureFab.size - closeIconShrink,
                  height: GestureFab.size - closeIconShrink,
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
              PadLayout.settingsCell,
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                color: current == PadLayout.settingsCell
                    ? colors.primary
                    : null,
                onPressed: onSettings,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _fade(Widget child) => AnimatedOpacity(
    opacity: revealed ? 1 : 0,
    duration: _duration,
    child: child,
  );

  Widget _cell(int cell, Widget child) {
    final center = layout.centerOf(cell);
    final size = layout.cellSize;
    return Positioned(
      left: center.dx - size.width / 2,
      top: center.dy - size.height / 2,
      width: size.width,
      height: size.height,
      child: Center(child: child),
    );
  }
}
