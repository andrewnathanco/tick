import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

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

  Command copyWith({String? name, List<int>? chain, CommandSymbol? symbol}) =>
      Command(
        id: id,
        name: name ?? this.name,
        chain: chain ?? this.chain,
        symbol: symbol ?? this.symbol,
      );

  @override
  bool operator ==(Object other) =>
      other is Command &&
      other.id == id &&
      other.name == name &&
      listEquals(other.chain, chain) &&
      other.symbol == symbol;

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(chain), symbol);

  @override
  String toString() => 'Command($name, $chain)';
}

/// How a command is shown: an emoji or an icon.
sealed class CommandSymbol {
  const CommandSymbol();
}

class EmojiSymbol extends CommandSymbol {
  const EmojiSymbol(this.emoji);

  final String emoji;

  @override
  bool operator ==(Object other) =>
      other is EmojiSymbol && other.emoji == emoji;

  @override
  int get hashCode => emoji.hashCode;
}

/// One of the [commandIcons], by name, so it can be saved.
class IconSymbol extends CommandSymbol {
  const IconSymbol(this.name);

  final String name;

  /// The icon, or a placeholder for a name this version doesn't know.
  IconData get icon => commandIcons[name] ?? Icons.help_outline;

  @override
  bool operator ==(Object other) => other is IconSymbol && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// The icons a command can use, by the name they're saved under. Names must
/// never change once released, or saved commands lose their icon.
const commandIcons = <String, IconData>{
  'note': Icons.edit_note,
  'check': Icons.check_circle_outline,
  'list': Icons.list,
  'inbox': Icons.inbox_outlined,
  'cart': Icons.shopping_cart_outlined,
  'timer': Icons.timer_outlined,
  'alarm': Icons.alarm,
  'calendar': Icons.calendar_today_outlined,
  'idea': Icons.lightbulb_outline,
  'star': Icons.star_outline,
  'heart': Icons.favorite_border,
  'bolt': Icons.bolt,
  'link': Icons.link,
  'mail': Icons.mail_outline,
  'phone': Icons.phone_outlined,
  'home': Icons.home_outlined,
  'work': Icons.work_outline,
  'book': Icons.menu_book_outlined,
  'music': Icons.music_note_outlined,
  'food': Icons.restaurant,
  'water': Icons.water_drop_outlined,
  'fitness': Icons.fitness_center,
  'money': Icons.attach_money,
  'flag': Icons.flag_outlined,
};
