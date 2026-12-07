import 'package:material_ui/material_ui.dart';

/// How a command or a list is shown: an emoji or an icon.
sealed class AppSymbol {
  const AppSymbol();
}

class EmojiSymbol extends AppSymbol {
  const EmojiSymbol(this.emoji);

  final String emoji;

  @override
  bool operator ==(Object other) =>
      other is EmojiSymbol && other.emoji == emoji;

  @override
  int get hashCode => emoji.hashCode;
}

/// One of the [symbolIcons], by name, so it can be saved.
class IconSymbol extends AppSymbol {
  const IconSymbol(this.name);

  final String name;

  /// The icon, or a placeholder for a name this version doesn't know.
  IconData get icon => symbolIcons[name] ?? Icons.help_outline;

  @override
  bool operator ==(Object other) => other is IconSymbol && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// The icons a command or list can use, by the name they're saved under.
/// Names must never change once released, or saved commands and lists lose
/// their icon.
const symbolIcons = <String, IconData>{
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
