import 'package:tick/data/task_list_format.dart';

/// Which of a list's items to show.
///
/// Each list has one, its default view; it's kept in the vault's settings.
/// Filtered views made from several lists can reuse it later, which is why
/// it's a filter rather than a switch.
class ItemFilter {
  const ItemFilter({this.hideDone = false});

  /// Shows everything: what a list has until its filter is changed.
  static const all = ItemFilter();

  /// Whether ticked-off items are left out.
  final bool hideDone;

  bool get showsAll => this == all;

  bool matches(TaskItem item) => !(hideDone && item.done);

  ItemFilter copyWith({bool? hideDone}) =>
      ItemFilter(hideDone: hideDone ?? this.hideDone);

  static const _doneKey = 'done';

  /// e.g. `{"done": "hide"}`. Empty for [all].
  Map<String, Object?> toJson() => {if (hideDone) _doneKey: 'hide'};

  /// Reads [toJson]'s output. Anything it doesn't recognize shows all.
  factory ItemFilter.fromJson(Object? json) {
    if (json is! Map<String, Object?>) return all;
    return ItemFilter(hideDone: json[_doneKey] == 'hide');
  }

  @override
  bool operator ==(Object other) =>
      other is ItemFilter && other.hideDone == hideDone;

  @override
  int get hashCode => hideDone.hashCode;

  @override
  String toString() => 'ItemFilter(hideDone: $hideDone)';
}
