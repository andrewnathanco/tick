import 'package:material_ui/material_ui.dart';
import 'package:tick/models/app_symbol.dart';

/// A command's or list's emoji or icon, [size] across.
class SymbolView extends StatelessWidget {
  const SymbolView(this.symbol, {super.key, this.size = 28, this.color});

  final AppSymbol symbol;
  final double size;

  /// An icon's color. Defaults to the theme's primary color; emoji keep
  /// their own.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: switch (symbol) {
          EmojiSymbol(:final emoji) => Text(
            emoji,
            style: TextStyle(fontSize: size * 0.8, height: 1),
            textAlign: TextAlign.center,
          ),
          IconSymbol(:final icon) => Icon(
            icon,
            size: size,
            color: color ?? Theme.of(context).colorScheme.primary,
          ),
        },
      ),
    );
  }
}
