import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/chain_cubit.dart';
import 'package:tick/screens/home/widgets/chain_painter.dart';
import 'package:tick/screens/home/widgets/command_symbol_view.dart';
import 'package:tick/screens/home/widgets/gesture_fab.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

/// Draws the command pad's cells: 15 chain dots, then lists, X and
/// settings.
class CommandGrid extends StatelessWidget {
  const CommandGrid({
    super.key,
    required this.layout,
    required this.onPickList,
    required this.onSettings,
    required this.revealed,
    required this.holdProgress,
    required this.closeProgress,
    required this.openProgress,
    required this.button,
    this.nextDots,
    this.completions,
  });

  final PadLayout layout;
  final VoidCallback onSettings;
  final VoidCallback onPickList;

  /// Whether the button is being dragged. Everything but settings is hidden
  /// until then.
  final bool revealed;

  /// How far the hold on the current dot has got, from 0 to 1.
  final Animation<double> holdProgress;

  /// How far the hold to lock in the chain has got, from 0 to 1.
  final Animation<double> closeProgress;

  /// How far the hold to open lists or settings has got, from 0 to 1.
  final Animation<double> openProgress;

  /// The button's center while dragging, for the chain's trailing line.
  final ValueListenable<Offset> button;

  /// Which dots continue the chain toward a command; they get a ring.
  final Set<int> Function(List<int> chain)? nextDots;

  /// The commands the chain is one dot away from, by the dot that completes
  /// each. Those dots show the command's symbol instead of a plain dot.
  final Map<int, Command> Function(List<int> chain)? completions;

  static const _duration = Duration(milliseconds: 100);
  static const closeIconShrink = 25;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return BlocBuilder<ChainCubit, ChainState>(
      buildWhen: (previous, current) =>
          previous.currentCell != current.currentCell ||
          previous.chain != current.chain,
      builder: (context, state) {
        final current = state.currentCell;
        final registered = state.chain.toSet();
        final lastDot = state.chain.isEmpty ? null : state.chain.last;
        final cubit = context.read<ChainCubit>();
        final suggested = nextDots?.call(state.chain) ?? const <int>{};
        // from the first dot on: one-dot commands complete from an empty
        // chain (the dots are hidden until the button is dragged anyway)
        final completing =
            completions?.call(state.chain) ?? const <int, Command>{};
        final visits = <int, int>{};
        for (final cell in state.chain) {
          visits[cell] = (visits[cell] ?? 0) + 1;
        }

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

            // lines between registered dots, behind the dots
            Positioned.fill(
              child: IgnorePointer(
                child: _fade(
                  CustomPaint(
                    painter: ChainPainter(
                      layout: layout,
                      chain: state.chain,
                      button: button,
                      color: colors.primary,
                    ),
                  ),
                ),
              ),
            ),

            for (var cell = 0; cell < PadLayout.dotCount; cell++)
              _cell(
                cell,
                // dots never take taps, so the content behind stays usable
                IgnorePointer(
                  child: _fade(
                    // dots that can't come next are faded
                    AnimatedOpacity(
                      opacity:
                          registered.contains(cell) || cubit.canRegister(cell)
                          ? 1
                          : 0.4,
                      duration: _duration,
                      child: AnimatedSwitcher(
                        duration: _duration,
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: switch (completing[cell]) {
                          final command? => CommandSymbolView(
                            command.symbol,
                            key: ValueKey(command.id),
                          ),
                          null => AnimatedContainer(
                            key: const ValueKey('dot'),
                            duration: _duration,
                            width: _dotSize(
                              cell == current,
                              registered.contains(cell),
                            ),
                            height: _dotSize(
                              cell == current,
                              registered.contains(cell),
                            ),
                            decoration: BoxDecoration(
                              color:
                                  cell == current || registered.contains(cell)
                                  ? colors.primary
                                  : colors.outlineVariant,
                              shape: BoxShape.circle,
                            ),
                          ),
                        },
                      ),
                    ),
                  ),
                ),
              ),

            // how many times a dot appears in the chain, when more than once
            for (final MapEntry(key: cell, value: count) in visits.entries)
              if (count > 1)
                _cell(
                  cell,
                  IgnorePointer(
                    child: _fade(
                      Transform.translate(
                        offset: const Offset(16, -16),
                        child: Text(
                          '$count',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),

            // rings on the dots that lead toward a command
            // (dots showing a command's symbol go without)
            for (final cell in suggested)
              if (cell >= 0 &&
                  cell < PadLayout.dotCount &&
                  !completing.containsKey(cell))
                _cell(
                  cell,
                  IgnorePointer(
                    child: _fade(
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.tertiary, width: 2),
                        ),
                      ),
                    ),
                  ),
                ),

            // the hold ring on the current dot
            if (current != null && current < PadLayout.dotCount)
              _cell(
                current,
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: holdProgress,
                    builder: (context, _) => holdProgress.value == 0
                        ? const SizedBox()
                        : SizedBox.square(
                            dimension: 44,
                            child: CircularProgressIndicator(
                              value: holdProgress.value,
                              strokeWidth: 3,
                            ),
                          ),
                  ),
                ),
              ),

            // the lock-in ring: larger, in a different color, on the last
            // dot while the button stays there
            if (lastDot != null)
              _cell(
                lastDot,
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: closeProgress,
                    builder: (context, _) => closeProgress.value == 0
                        ? const SizedBox()
                        : SizedBox.square(
                            dimension: 64,
                            child: CircularProgressIndicator(
                              value: closeProgress.value,
                              strokeWidth: 3,
                              color: colors.tertiary,
                            ),
                          ),
                  ),
                ),
              ),

            // the same ring on lists or settings while holding to open it
            if (current == PadLayout.pickListCell ||
                current == PadLayout.settingsCell)
              _cell(
                current!,
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: openProgress,
                    builder: (context, _) => openProgress.value == 0
                        ? const SizedBox()
                        : SizedBox.square(
                            dimension: 64,
                            child: CircularProgressIndicator(
                              value: openProgress.value,
                              strokeWidth: 2,
                              color: colors.tertiary,
                            ),
                          ),
                  ),
                ),
              ),

            // the list picker stays visible at rest
            _cell(
              PadLayout.pickListCell,
              IconButton(
                tooltip: 'Lists',
                icon: const Icon(Icons.format_list_bulleted),
                color: current == PadLayout.pickListCell
                    ? colors.primary
                    : null,
                onPressed: onPickList,
              ),
            ),

            // cancel: hidden under the button until it's dragged away
            _cell(
              PadLayout.homeCell,
              IgnorePointer(
                child: _fade(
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

  static double _dotSize(bool isCurrent, bool isRegistered) {
    if (isCurrent) return 20;
    if (isRegistered) return 16;
    return 12;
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
