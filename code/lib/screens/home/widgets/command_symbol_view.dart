import 'package:material_ui/material_ui.dart';
import 'package:tick/models/command.dart';

/// A command's emoji or icon, [size] across.
class CommandSymbolView extends StatelessWidget {
  const CommandSymbolView(this.symbol, {super.key, this.size = 28});

  final CommandSymbol symbol;
  final double size;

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
            color: Theme.of(context).colorScheme.primary,
          ),
        },
      ),
    );
  }
}
