import 'package:tick/data/task_list_format.dart';

/// A list's own settings, kept in its frontmatter under `tick-` keys so
/// they move with the file and show in Obsidian's properties:
///
/// ```markdown
/// ---
/// tick-hide-done: true
/// ---
/// ```
///
/// `tick-filter`, a list of criteria, is planned; see
/// `docs/architecture/list-files.md`.
class ListOptions {
  const ListOptions({this.hideDone = false});

  /// The frontmatter key for [hideDone].
  static const hideDoneKey = 'tick-hide-done';

  /// [list]'s options, from its frontmatter. Anything missing or not
  /// understood is left at its default.
  factory ListOptions.of(TaskList list) =>
      ListOptions(hideDone: list.properties[hideDoneKey] == true);

  /// Whether ticked-off items are left out.
  final bool hideDone;

  /// Whether [item] shows in the list.
  bool shows(TaskItem item) => !(hideDone && item.done);

  @override
  bool operator ==(Object other) =>
      other is ListOptions && other.hideDone == hideDone;

  @override
  int get hashCode => hideDone.hashCode;
}
