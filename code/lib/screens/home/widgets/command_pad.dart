import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/chain_cubit.dart';
import 'package:tick/screens/home/widgets/command_grid.dart';
import 'package:tick/screens/home/widgets/gesture_fab.dart';
import 'package:tick/screens/home/widgets/pad_layer.dart';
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
    this.layers,
    this.holdDuration = const Duration(milliseconds: 10),
    this.layerDuration = const Duration(milliseconds: 200),
    this.closeDuration = const Duration(milliseconds: 1000),
    this.openDuration = const Duration(milliseconds: 30),
  });

  final VoidCallback onTap;

  /// Called with what happened: the list picker or settings opened, a chain
  /// let go of (to run, with any dots picked in layers after it), or a
  /// chain held on its last dot (to edit).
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

  /// What each layer after the chain offers (see [PadLayers]). A chain
  /// held on its last dot for [layerDuration] locks in the layer after it,
  /// if this gives one. Without it, there are no layers.
  final PadLayers? layers;

  /// How long the button must stay on a dot to register it, or on the
  /// previous dot to undo the last one. In a layer, how long to stay on a
  /// dot to pick it.
  final Duration holdDuration;

  /// How long the button must stay on the last registered dot to lock in
  /// the layer after the chain, when [layers] gives one. Shorter than
  /// [closeDuration]: holding on still edits.
  final Duration layerDuration;

  /// How long the button must stay on the last registered dot to edit the
  /// chain's command instead of running it. (Letting go runs it straight
  /// away.)
  final Duration closeDuration;

  /// How long the button must stay on the lists or settings cell to open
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

  /// Fills while the button stays on the last registered dot, then sends
  /// the chain to be edited.
  late final _close =
      AnimationController(vsync: this, duration: widget.closeDuration)
        ..addListener(_onCloseTick)
        ..addStatusListener(_onCloseStatus);

  /// Fills while the button stays on lists or settings, then opens it.
  late final _open = AnimationController(
    vsync: this,
    duration: widget.openDuration,
  )..addStatusListener(_onOpenStatus);

  /// The button's center while dragging, for drawing the chain's trailing
  /// line without rebuilding the pad every frame.
  final _button = ValueNotifier(Offset.zero);

  bool _revealed = false;

  /// The choices in the layer showing, once one is locked in.
  Map<int, PadChoice>? _choices;

  /// Set once a chain locks in: the button goes home and ignores movement
  /// until the finger lifts.
  bool _locked = false;

  static const _fadeDuration = Duration(milliseconds: 100);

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
      if (_choices != null) setState(() => _choices = null);
    }

    if (cell != null) HapticFeedback.selectionClick();
    _chain.enter(cell);
    _restartTimers(cell);
  }

  /// Starts the right timer for [cell]: the hold timer for a dot that can be
  /// registered next or for the previous dot (undo), the open timer for
  /// lists and settings, or the close timer for the last registered dot.
  void _restartTimers(int? cell) {
    _hold.reset();
    _close.reset();
    _open.reset();
    if (cell == null) return;

    if (cell == PadLayout.pickListCell || cell == PadLayout.settingsCell) {
      _open.forward();
      return;
    }

    // in a layer: hold on one of its dots to pick it
    if (_chain.state.inLayer) {
      if ((_choices?.containsKey(cell) ?? false) && cell != _chain.state.pick) {
        _hold.forward();
      }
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
    if (_chain.state.inLayer) return;
    if (chain.isNotEmpty && _chain.state.currentCell == chain.last) {
      _close.forward(from: 0);
    }
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final cell = _chain.state.currentCell;
    if (cell == null) return;

    if (_chain.state.inLayer) {
      _chain.pick(cell);
      HapticFeedback.mediumImpact();
      _hold.reset();
      return;
    }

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

  /// Locks in the layer after the chain once the hold on its last dot
  /// passes [CommandPad.layerDuration], if the chain's command picks
  /// something. The hold carries on toward editing.
  void _onCloseTick() {
    final state = _chain.state;
    if (state.inLayer || state.chain.isEmpty) return;
    if (state.currentCell != state.chain.last) return;
    final held = widget.closeDuration * _close.value;
    if (held < widget.layerDuration) return;
    final choices = widget.layers?.call(state.path);
    if (choices == null) return;

    HapticFeedback.mediumImpact();
    _chain.lockLayer();
    setState(() => _choices = choices);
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
      _choices = null;
    });
    widget.onResult(EditCommand(chain));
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
      _choices = null;
    });

    if (cell == PadLayout.settingsCell) {
      widget.onResult(const OpenSettings());
    } else if (cell == PadLayout.pickListCell) {
      widget.onResult(const OpenPickList());
    }
  }

  /// Letting go with a chain in progress sends it to be run, with the dot
  /// picked in each layer after it, unless holding already sent it to be
  /// edited. With no chain (or back on the X), nothing happens.
  void _onDragEnd() {
    final ChainState(:chain, :picks) = _chain.state;
    final lockIn = !_locked && chain.isNotEmpty;

    setState(() {
      _revealed = false;
      _locked = false;
      _choices = null;
    });
    _hold.reset();
    _close.reset();
    _open.reset();
    _chain.reset();

    if (lockIn) {
      HapticFeedback.mediumImpact();
      widget.onResult(LockedIn(chain, picks: picks));
    }
  }

  /// Where on the hold ring the layer locks in, from 0 to 1.
  double get _layerMark =>
      widget.layerDuration.inMicroseconds / widget.closeDuration.inMicroseconds;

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
                  onPickList: () => widget.onResult(const OpenPickList()),
                  revealed: _revealed,
                  holdProgress: _hold,
                  closeProgress: _close,
                  openProgress: _open,
                  button: _button,
                  nextDots: widget.nextDots,
                  completions: widget.completions,
                  choices: _choices,
                  layerMark: _layerMark,
                  canLockLayer: widget.layers == null
                      ? null
                      : (path) => widget.layers!(path) != null,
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
