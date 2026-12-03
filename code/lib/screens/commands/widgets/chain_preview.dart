import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/home/widgets/chain_painter.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

/// A small, read-only copy of the pad showing [chain]: where it starts (the
/// ring, where the button sits) and the dots it passes through.
class ChainPreview extends StatefulWidget {
  const ChainPreview({super.key, required this.chain});

  final List<int> chain;

  static const height = 200.0;

  @override
  State<ChainPreview> createState() => _ChainPreviewState();
}

class _ChainPreviewState extends State<ChainPreview> {
  /// Where the chain's trailing line ends: on its last dot, so none shows.
  final _end = ValueNotifier(Offset.zero);

  @override
  void dispose() {
    _end.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final chain = widget.chain;

    return SizedBox(
      height: ChainPreview.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = PadLayout(constraints.biggest);
          _end.value = layout.centerOf(
            chain.isEmpty ? PadLayout.homeCell : chain.last,
          );
          final ring = layout.cellSide * 0.5;

          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: ChainPainter(
                    layout: layout,
                    chain: chain,
                    button: _end,
                    color: colors.primary,
                  ),
                ),
              ),
              _at(
                layout,
                PadLayout.homeCell,
                Container(
                  width: ring,
                  height: ring,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.outline, width: 2),
                  ),
                ),
              ),
              for (var cell = 0; cell < PadLayout.dotCount; cell++)
                _at(layout, cell, _dot(colors, cell)),
            ],
          );
        },
      ),
    );
  }

  Widget _dot(ColorScheme colors, int cell) {
    final chain = widget.chain;
    final inChain = chain.contains(cell);
    final isLast = chain.isNotEmpty && chain.last == cell;
    final size = isLast ? 16.0 : (inChain ? 12.0 : 8.0);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: inChain ? colors.primary : colors.outlineVariant,
      ),
    );
  }

  Widget _at(PadLayout layout, int cell, Widget child) {
    final center = layout.centerOf(cell);
    final side = layout.cellSide;
    return Positioned(
      left: center.dx - side / 2,
      top: center.dy - side / 2,
      width: side,
      height: side,
      child: Center(child: child),
    );
  }
}
