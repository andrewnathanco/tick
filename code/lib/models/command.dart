import 'package:flutter/widgets.dart';

/// A command: a name, the chain of dots that triggers it, and the symbol
/// that marks it on the pad.
class Command {
  const Command({
    required this.id,
    required this.name,
    required this.chain,
    required this.symbol,
  });

  final String id;
  final String name;

  /// Cell indices in order, e.g. `[10, 7, 4]`.
  final List<int> chain;

  /// Shown on the dot that would complete the chain, once the chain is one
  /// dot away from it.
  final CommandSymbol symbol;
}

/// How a command is shown: an emoji or an icon.
sealed class CommandSymbol {
  const CommandSymbol();
}

class EmojiSymbol extends CommandSymbol {
  const EmojiSymbol(this.emoji);

  final String emoji;
}

class IconSymbol extends CommandSymbol {
  const IconSymbol(this.icon);

  final IconData icon;
}
