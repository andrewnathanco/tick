import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

/// Draws the chain: lines between registered dots, older segments lighter,
/// and a faint line from the last dot to the button.
class ChainPainter extends CustomPainter {
  ChainPainter({
    required this.layout,
    required this.chain,
    required this.button,
    required this.color,
  }) : super(repaint: button);

  final PadLayout layout;
  final List<int> chain;

  /// The button's center, in the pad's coordinates. Repaints as it moves.
  final ValueListenable<Offset> button;
  final Color color;

  static const _oldestAlpha = 0.35;
  static const _trailAlpha = 0.3;

  @override
  void paint(Canvas canvas, Size size) {
    if (chain.isEmpty) return;

    final paint = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final segments = chain.length - 1;
    for (var i = 0; i < segments; i++) {
      // oldest segment is faintest, newest is full strength
      final t = segments == 1 ? 1.0 : i / (segments - 1);
      paint.color = color.withValues(
        alpha: _oldestAlpha + (1 - _oldestAlpha) * t,
      );
      canvas.drawLine(
        layout.centerOf(chain[i]),
        layout.centerOf(chain[i + 1]),
        paint,
      );
    }

    paint.color = color.withValues(alpha: _trailAlpha);
    canvas.drawLine(layout.centerOf(chain.last), button.value, paint);
  }

  @override
  bool shouldRepaint(ChainPainter oldDelegate) =>
      oldDelegate.chain != chain ||
      oldDelegate.color != color ||
      oldDelegate.layout.size != layout.size ||
      oldDelegate.button != button;
}
