import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/models/list_options.dart';

/// An item that matched, and where it is.
typedef ItemHit = ({ListRef list, TaskItem item});

/// What was picked from search results: a list, or an item in it.
typedef SearchPick = ({ListRef list, ItemHit? hit});

/// What matched a search: lists by name, then items, open ones first.
typedef SearchResults = ({List<ListRef> lists, List<ItemHit> items});

/// Every list in the vault, loaded once when search opens, so results can
/// be filtered on each key press without reading files. Null while loading.
class SearchCubit extends Cubit<List<(ListRef, TaskList)>?> {
  SearchCubit(this._lists) : super(null);

  final ListsRepository _lists;

  /// Reads every list. Search can be closed before that finishes: then it
  /// stops, and nothing is shown.
  Future<void> load() async {
    final all = <(ListRef, TaskList)>[];
    for (final list in await _lists.lists()) {
      if (isClosed) return;
      try {
        all.add((list, await _lists.read(list.path)));
      } catch (_) {
        // an unreadable list just doesn't show up in results
      }
    }
    if (!isClosed) emit(all);
  }

  /// The icon to show for [list]: its own, or the default.
  AppSymbol iconFor(ListRef list) {
    for (final (ref, contents) in state ?? const <(ListRef, TaskList)>[]) {
      if (ref == list) return ListOptions.of(contents).iconFor(list);
    }
    return ListOptions.defaultIcon(list);
  }

  /// Lists and items containing [query], ignoring case. Nothing for an empty
  /// query.
  SearchResults search(String query) {
    final loaded = state;
    final needle = query.trim().toLowerCase();
    if (loaded == null || needle.isEmpty) return (lists: [], items: []);

    final lists = <ListRef>[];
    final open = <ItemHit>[];
    final done = <ItemHit>[];
    for (final (list, contents) in loaded) {
      if (list.name.toLowerCase().contains(needle)) lists.add(list);
      for (final item in contents.items) {
        if (!item.text.toLowerCase().contains(needle)) continue;
        (item.done ? done : open).add((list: list, item: item));
      }
    }
    return (lists: lists, items: [...open, ...done]);
  }
}
