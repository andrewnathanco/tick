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
    this.holdDuration = const Duration(milliseconds: 100),
  });

  final VoidCallback onTap;
  final VoidCallback onSettings;
  final VoidCallback onSearch;

  /// The home screen's content, shown behind the pad and hidden while
  /// dragging.
  final Widget? child;

  /// How long the button must stay on a dot to register it.
  final Duration holdDuration;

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

  bool _revealed = false;

  static const _fadeDuration = Duration(milliseconds: 150);

  @override
  void dispose() {
    _hold.dispose();
    _chain.close();
    super.dispose();
  }

  void _onDragStart() {
    setState(() => _revealed = true);
    _chain.enter(PadLayout.homeCell); // the drag starts on the X
  }

  void _onDragUpdate(Offset offset, PadLayout layout) {
    final current = _chain.state.currentCell;
    final cell = layout.cellAt(layout.home + offset, current: current);
    if (cell == current) return;

    if (cell != null) HapticFeedback.selectionClick();
    _chain.enter(cell);
    _restartHold(cell);
  }

  /// Starts the hold timer if [cell] is a dot that can be registered next.
  void _restartHold(int? cell) {
    _hold.reset();
    if (cell != null && _chain.canRegister(cell)) _hold.forward();
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final cell = _chain.state.currentCell;
    if (cell == null) return;

    _chain.register(cell);
    HapticFeedback.mediumImpact();
    _hold.reset(); // hide the ring once it's registered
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
                ),
              ),
              Positioned(
                left: home.dx - GestureFab.size / 2,
                top: home.dy - GestureFab.size / 2,
                child: GestureFab(
                  onPressed: widget.onTap,
                  onDragStart: _onDragStart,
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
