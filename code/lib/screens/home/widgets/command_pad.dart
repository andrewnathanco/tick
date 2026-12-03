import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/chain_cubit.dart';
import 'package:tick/screens/home/widgets/command_grid.dart';
import 'package:tick/screens/home/widgets/gesture_fab.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';
import 'package:tick/screens/home/widgets/pad_result.dart';

/// The main button and the grid of command dots it's dragged over.
class CommandPad extends StatefulWidget {
  const CommandPad({
    super.key,
    required this.onTap,
    required this.onResult,
    this.child,
    this.nextDots,
    this.completions,
    this.hintBuilder,
    this.holdDuration = const Duration(milliseconds: 10),
    this.closeDuration = const Duration(milliseconds: 1000),
    this.openDuration = const Duration(milliseconds: 30),
  });

  final VoidCallback onTap;

  /// Called with what happened: search or settings opened, a chain locked
  /// in, or a chain cancelled.
  final ValueChanged<PadResult> onResult;

  /// The home screen's content, shown behind the pad and hidden while
  /// dragging.
  final Widget? child;

  /// Which dots continue the chain toward a command, ringed on the grid.
  /// Called with the chain so far (empty before the first dot).
  final Set<int> Function(List<int> chain)? nextDots;

  /// The commands the chain is one dot away from, by the dot that completes
  /// each. Those dots show the command's symbol.
  final Map<int, Command> Function(List<int> chain)? completions;

  /// Builds a hint shown above the grid once a chain has started, such as
  /// the commands it could still become.
  final Widget Function(BuildContext context, List<int> chain)? hintBuilder;

  /// How long the button must stay on a dot to register it, or on the
  /// previous dot to undo the last one.
  final Duration holdDuration;

  /// How long the button must stay on the last registered dot to lock in
  /// the chain.
  final Duration closeDuration;

  /// How long the button must stay on the search or settings cell to open
  /// it. Works with or without a chain in progress; opening drops the chain.
  final Duration openDuration;

  @override
  State<CommandPad> createState() => _CommandPadState();
}

class _CommandPadState extends State<CommandPad> with TickerProviderStateMixin {
  final _chain = ChainCubit();

  /// Fills while the button stays on a dot, then registers it (or undoes the
  /// last dot, when it's the previous one).
  late final _hold = AnimationController(
    vsync: this,
    duration: widget.holdDuration,
  )..addStatusListener(_onHoldStatus);

  /// Fills while the button stays on the last registered dot, then locks in
  /// the chain.
  late final _close = AnimationController(
    vsync: this,
    duration: widget.closeDuration,
  )..addStatusListener(_onCloseStatus);

  /// Fills while the button stays on search or settings, then opens it.
  late final _open = AnimationController(
    vsync: this,
    duration: widget.openDuration,
  )..addStatusListener(_onOpenStatus);

  /// The button's center while dragging, for drawing the chain's trailing
  /// line without rebuilding the pad every frame.
  final _button = ValueNotifier(Offset.zero);

  bool _revealed = false;

  /// Set once a chain locks in: the button goes home and ignores movement
  /// until the finger lifts.
  bool _locked = false;

  static const _fadeDuration = Duration(milliseconds: 150);

  @override
  void didUpdateWidget(CommandPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    // timings can change in settings while the pad is showing
    _hold.duration = widget.holdDuration;
    _close.duration = widget.closeDuration;
    _open.duration = widget.openDuration;
  }

  @override
  void dispose() {
    _hold.dispose();
    _close.dispose();
    _open.dispose();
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
    if (_locked) return;
    _button.value = layout.home + offset;
    final current = _chain.state.currentCell;
    final cell = layout.cellAt(layout.home + offset, current: current);
    if (cell == current) return;
    if (cell == PadLayout.homeCell) {
      _hold.reset();
      _close.reset();
      _chain.reset();
    }

    if (cell != null) HapticFeedback.selectionClick();
    _chain.enter(cell);
    _restartTimers(cell);
  }

  /// Starts the right timer for [cell]: the hold timer for a dot that can be
  /// registered next or for the previous dot (undo), the open timer for
  /// search and settings, or the close timer for the last registered dot.
  void _restartTimers(int? cell) {
    _hold.reset();
    _close.reset();
    _open.reset();
    if (cell == null) return;

    if (cell == PadLayout.searchCell || cell == PadLayout.settingsCell) {
      _open.forward();
      return;
    }

    if (_chain.canRegister(cell) || cell == _chain.previousCell) {
      _hold.forward();
    } else {
      _startCloseIfOnLastDot();
    }
  }

  void _startCloseIfOnLastDot() {
    final chain = _chain.state.chain;
    if (chain.isNotEmpty && _chain.state.currentCell == chain.last) {
      _close.forward(from: 0);
    }
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final cell = _chain.state.currentCell;
    if (cell == null) return;

    if (cell == _chain.previousCell) {
      _chain.undo();
    } else {
      _chain.register(cell);
    }
    HapticFeedback.mediumImpact();
    _hold.reset(); // hide the ring

    // either way, the button is now on the last dot (if any)
    _startCloseIfOnLastDot();
  }

  void _onCloseStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    HapticFeedback.heavyImpact();
    final chain = _chain.state.chain;

    _hold.reset();
    _close.reset();
    _chain.reset();
    setState(() {
      _locked = true;
      _revealed = false;
    });
    widget.onResult(LockedIn(chain));
  }

  void _onOpenStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final cell = _chain.state.currentCell;
    HapticFeedback.heavyImpact();

    // like locking in: send the button home and drop the chain
    _hold.reset();
    _open.reset();
    _chain.reset();
    setState(() {
      _locked = true;
      _revealed = false;
    });

    if (cell == PadLayout.settingsCell) {
      widget.onResult(const OpenSettings());
    } else if (cell == PadLayout.searchCell) {
      widget.onResult(const OpenSearch());
    }
  }

  void _onDragEnd() {
    final cancelled = !_locked && _chain.state.chain.isNotEmpty;
    final chain = _chain.state.chain;

    setState(() {
      _revealed = false;
      _locked = false;
    });
    _hold.reset();
    _close.reset();
    _open.reset();
    _chain.reset();

    if (cancelled) {
      widget.onResult(LockedIn(chain));
      HapticFeedback.mediumImpact();
      _hold.reset(); // hide the ring

      // either way, the button is now on the last dot (if any)
      _startCloseIfOnLastDot();
    }
  }

  /// The hint strip: in the space above the grid, or over the top row with a
  /// background when there isn't enough space.
  Widget hints(
    PadLayout layout,
    Widget Function(BuildContext, List<int>) builder,
  ) {
    const minHeight = 48.0;
    final hasSpace = layout.origin.dy >= minHeight;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: hasSpace ? layout.origin.dy : minHeight,
      child: IgnorePointer(
        child: BlocBuilder<ChainCubit, ChainState>(
          buildWhen: (previous, current) => previous.chain != current.chain,
          builder: (context, state) {
            final show = _revealed && state.chain.isNotEmpty;
            return AnimatedOpacity(
              opacity: show ? 1 : 0,
              duration: _fadeDuration,
              child: Container(
                color: hasSpace
                    ? null
                    : Theme.of(context).colorScheme.surface
                          .withValues(alpha: 0.9),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                child: show ? builder(context, state.chain) : null,
              ),
            );
          },
        ),
      ),
    );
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
                  onSettings: () => widget.onResult(const OpenSettings()),
                  onSearch: () => widget.onResult(const OpenSearch()),
                  revealed: _revealed,
                  holdProgress: _hold,
                  closeProgress: _close,
                  openProgress: _open,
                  button: _button,
                  nextDots: widget.nextDots,
                  completions: widget.completions,
                ),
              ),
              if (widget.hintBuilder != null)
                hints(layout, widget.hintBuilder!),
              Positioned(
                left: home.dx - GestureFab.size / 2,
                top: home.dy - GestureFab.size / 2,
                child: GestureFab(
                  onPressed: widget.onTap,
                  onDragStart: () => _onDragStart(layout),
                  onDragUpdate: (offset) => _onDragUpdate(offset, layout),
                  onDragEnd: _onDragEnd,
                  locked: _locked,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
