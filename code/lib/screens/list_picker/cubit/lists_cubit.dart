import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/models/list_options.dart';

/// The lists to pick from, and the icons of those read so far.
class ListChoices {
  const ListChoices(this.lists, {this.icons = const {}});

  /// The Inbox, then the rest by name.
  final List<ListRef> lists;

  /// Each list's own icon, by path. Lists without one, or not read yet,
  /// aren't in it.
  final Map<String, AppSymbol> icons;

  /// The icon to show for [list]: its own, or the default.
  AppSymbol iconFor(ListRef list) =>
      icons[list.path] ?? ListOptions.defaultIcon(list);

  @override
  bool operator ==(Object other) =>
      other is ListChoices &&
      listEquals(other.lists, lists) &&
      mapEquals(other.icons, icons);

  @override
  int get hashCode => Object.hash(Object.hashAll(lists), icons.length);

  @override
  String toString() => 'ListChoices($lists, $icons)';
}

/// The vault's lists to pick from. Null while loading.
class ListsCubit extends Cubit<ListChoices?> {
  ListsCubit(this._lists) : super(null);

  final ListsRepository _lists;

  /// Shows the lists by name straight away, then with their icons once
  /// every list has been read.
  Future<void> load() async {
    final lists = await _lists.lists();
    if (isClosed) return;
    emit(ListChoices(lists, icons: state?.icons ?? const {}));

    final icons = <String, AppSymbol>{};
    for (final list in lists) {
      try {
        if ((await _lists.optionsOf(list.path)).icon case final icon?) {
          icons[list.path] = icon;
        }
      } catch (_) {
        // an unreadable list keeps the default icon
      }
      if (isClosed) return;
    }
    if (!mapEquals(icons, state?.icons)) emit(ListChoices(lists, icons: icons));
  }

  /// Creates a list and reloads. Throws [ArgumentError] for a bad or taken
  /// name, leaving the lists as they were.
  Future<ListRef> create(String name) async {
    final list = await _lists.createList(name);
    await load();
    return list;
  }
}
