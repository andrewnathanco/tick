import 'package:material_ui/material_ui.dart';

/// The main button: tap it, or drag it around and it snaps back on release.
class GestureFab extends StatefulWidget {
  const GestureFab({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<GestureFab> createState() => _GestureFabState();
}

class _GestureFabState extends State<GestureFab> {
  Offset _drag = Offset.zero;
  bool _dragging = false;

  void _reset() {
    setState(() {
      _dragging = false;
      _drag = Offset.zero; // send the button home
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (_) => setState(() => _dragging = true),
      onPanUpdate: (details) => setState(() => _drag += details.delta),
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
