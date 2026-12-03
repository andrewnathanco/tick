import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/home/cubit/chain_cubit.dart';
import 'package:tick/screens/home/widgets/command_grid.dart';
import 'package:tick/screens/home/widgets/gesture_fab.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

/// The main button and the grid of command dots it's dragged over.
class CommandPad extends StatefulWidget {
  const CommandPad({
    super.key,
    required this.onTap,
    required this.onSettings,
    required this.onSearch,
    this.child,
    this.holdDuration = const Duration(milliseconds: 10),
    this.undoRepeat = const Duration(milliseconds: 100),
  });

  final VoidCallback onTap;
  final VoidCallback onSettings;
  final VoidCallback onSearch;

  /// The home screen's content, shown behind the pad and hidden while
  /// dragging.
  final Widget? child;

  /// How long the button must stay on a dot to register it.
  final Duration holdDuration;

  /// While holding on undo, how often another dot is removed after the
  /// first.
  final Duration undoRepeat;

  @override
  State<CommandPad> createState() => _CommandPadState();
}

class _CommandPadState extends State<CommandPad>
    with SingleTickerProviderStateMixin {
  final _chain = ChainCubit();

  /// Fills while the button stays on a dot, and registers it when complete.
  late final _hold = AnimationController(
    vsync: this,
    duration: widget.holdDuration,
  )..addStatusListener(_onHoldStatus);

  /// The button's center while dragging, for drawing the chain's trailing
  /// line without rebuilding the pad every frame.
  final _button = ValueNotifier(Offset.zero);

  bool _revealed = false;

  static const _fadeDuration = Duration(milliseconds: 150);

  @override
  void dispose() {
    _hold.dispose();
    _button.dispose();
    _chain.close();
    super.dispose();
  }

  void _onDragStart(PadLayout layout) {
    _button.value = layout.home;
    setState(() => _revealed = true);
    _chain.enter(PadLayout.homeCell); // the drag starts on the X
  }

  void _onDragUpdate(Offset offset, PadLayout layout) {
    _button.value = layout.home + offset;
    final current = _chain.state.currentCell;
    final cell = layout.cellAt(layout.home + offset, current: current);
    if (cell == current) return;

    if (cell != null) HapticFeedback.selectionClick();
    _chain.enter(cell);
    _restartHold(cell);
  }

  /// Starts the hold timer if [cell] is a dot that can be registered next,
  /// or undo while there are dots to remove.
  void _restartHold(int? cell) {
    _hold
      ..reset()
      ..duration = widget.holdDuration;
    if (cell == null) return;

    final canUndo =
        cell == PadLayout.undoSearchCell && _chain.state.chain.isNotEmpty;
    if (_chain.canRegister(cell) || canUndo) _hold.forward();
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final cell = _chain.state.currentCell;
    if (cell == null) return;

    if (cell == PadLayout.undoSearchCell) {
      _chain.undo();
      HapticFeedback.mediumImpact();
      if (_chain.state.chain.isNotEmpty) {
        // keep removing, faster after the first
        _hold
          ..duration = widget.undoRepeat
          ..forward(from: 0);
        return;
      }
    } else {
      _chain.register(cell);
      HapticFeedback.mediumImpact();
    }
    _hold.reset(); // hide the ring
  }

  void _onDragEnd() {
    debugPrint('Chain: ${_chain.state.chain}');
    setState(() => _revealed = false);
    _hold.reset();
    _chain.reset();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _chain,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = PadLayout(constraints.biggest);
          final home = layout.home;

          return Stack(
            clipBehavior: Clip.none, // let the button be dragged anywhere
            children: [
              if (widget.child != null)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: _revealed,
                    child: AnimatedOpacity(
                      opacity: _revealed ? 0 : 1,
                      duration: _fadeDuration,
                      child: widget.child,
                    ),
                  ),
                ),
              Positioned.fill(
                child: CommandGrid(
                  layout: layout,
                  onSettings: widget.onSettings,
                  onSearch: widget.onSearch,
                  revealed: _revealed,
                  holdProgress: _hold,
                  button: _button,
                ),
              ),
              Positioned(
                left: home.dx - GestureFab.size / 2,
                top: home.dy - GestureFab.size / 2,
                child: GestureFab(
                  onPressed: widget.onTap,
                  onDragStart: () => _onDragStart(layout),
                  onDragUpdate: (offset) => _onDragUpdate(offset, layout),
                  onDragEnd: _onDragEnd,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
