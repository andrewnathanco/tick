import 'package:material_ui/material_ui.dart';

/// The main button: tap it, or drag it around and it snaps back on release.
class GestureFab extends StatefulWidget {
  const GestureFab({
    super.key,
    required this.onPressed,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
  });

  final VoidCallback onPressed;
  final VoidCallback? onDragStart;

  /// Called after each move with the button's offset from its home.
  final ValueChanged<Offset>? onDragUpdate;
  final VoidCallback? onDragEnd;

  /// Width and height of the button (FloatingActionButton.large).
  static const size = 96.0;

  @override
  State<GestureFab> createState() => _GestureFabState();
}

class _GestureFabState extends State<GestureFab> {
  Offset _drag = Offset.zero;
  bool _dragging = false;

  void _start() {
    setState(() => _dragging = true);
    widget.onDragStart?.call();
  }

  void _reset() {
    final wasDragging = _dragging;
    setState(() {
      _dragging = false;
      _drag = Offset.zero; // send the button home
    });
    if (wasDragging) widget.onDragEnd?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (_) => _start(),
      onPanUpdate: (details) {
        setState(() => _drag += details.delta);
        widget.onDragUpdate?.call(_drag);
      },
      onPanEnd: (_) => _reset(),
      onPanCancel: _reset,
      child: AnimatedContainer(
        // no delay while dragging, smooth return on release
        duration: _dragging ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(_drag.dx, _drag.dy, 0),
        child: FloatingActionButton.large(
          shape: const CircleBorder(),
          onPressed: widget.onPressed,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
