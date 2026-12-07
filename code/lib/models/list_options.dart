import 'dart:convert';

import 'package:material_ui/material_ui.dart' show StringCharacters;
import 'package:tick/data/task_list_format.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/models/list_ref.dart';

/// A list's own settings, kept in its frontmatter under `tick-` keys so
/// they move with the file and show in Obsidian's properties:
///
/// ```markdown
/// ---
/// tick-icon: "🛒"
/// tick-hide-done: true
/// ---
/// ```
///
/// `tick-filter`, a list of criteria, is planned; see
/// `docs/architecture/list-files.md`.
class ListOptions {
  const ListOptions({this.hideDone = false, this.icon});

  /// The frontmatter key for [hideDone].
  static const hideDoneKey = 'tick-hide-done';

  /// The frontmatter key for [icon].
  static const iconKey = 'tick-icon';

  /// [list]'s options, from its frontmatter. Anything missing or not
  /// understood is left at its default.
  factory ListOptions.of(TaskList list) {
    final properties = list.properties;
    return ListOptions(
      hideDone: properties[hideDoneKey] == true,
      icon: readIcon(properties[iconKey]),
    );
  }

  /// Whether ticked-off items are left out.
  final bool hideDone;

  /// The list's own emoji or icon, or null to show [defaultIcon].
  final AppSymbol? icon;

  /// Whether [item] shows in the list.
  bool shows(TaskItem item) => !(hideDone && item.done);

  /// The icon to show for [list]: its own, or the default for it.
  AppSymbol iconFor(ListRef list) => icon ?? defaultIcon(list);

  /// What a list without its own icon shows: an inbox for the Inbox, a
  /// list for the rest.
  static AppSymbol defaultIcon(ListRef list) =>
      IconSymbol(list.isInbox ? 'inbox' : 'list');

  /// A `tick-icon` value: the name of one of the [symbolIcons], or else an
  /// emoji (its first character, if more was typed). Null if it's missing,
  /// empty or not text.
  static AppSymbol? readIcon(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    final text = value.trim();
    if (symbolIcons.containsKey(text)) return IconSymbol(text);
    return EmojiSymbol(text.characters.first);
  }

  /// [icon] as a `tick-icon` value: an icon's name as is, an emoji quoted
  /// (so any emoji is valid YAML).
  static String writeIcon(AppSymbol icon) => switch (icon) {
    IconSymbol(:final name) => name,
    EmojiSymbol(:final emoji) => jsonEncode(emoji),
  };

  @override
  bool operator ==(Object other) =>
      other is ListOptions && other.hideDone == hideDone && other.icon == icon;

  @override
  int get hashCode => Object.hash(hideDone, icon);
}
