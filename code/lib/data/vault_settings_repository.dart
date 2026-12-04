import 'package:flutter/foundation.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_repository.dart';
import 'package:tick/models/item_filter.dart';

/// Settings that belong to one vault, so they follow it between devices.
class VaultSettings {
  const VaultSettings({
    this.defaultList = ListRef.inbox,
    this.filters = const {},
  });

  /// The list the app opens on.
  final ListRef defaultList;

  /// Each list's filter, by path. Lists that show everything aren't here.
  final Map<String, ItemFilter> filters;

  /// [list]'s filter: [ItemFilter.all] unless it was changed.
  ItemFilter filterFor(ListRef list) => filters[list.path] ?? ItemFilter.all;

  VaultSettings copyWith({
    ListRef? defaultList,
    Map<String, ItemFilter>? filters,
  }) => VaultSettings(
    defaultList: defaultList ?? this.defaultList,
    filters: filters ?? this.filters,
  );

  /// With [list]'s filter set to [filter].
  VaultSettings withFilter(ListRef list, ItemFilter filter) => copyWith(
    filters: {
      for (final MapEntry(:key, :value) in filters.entries)
        if (key != list.path) key: value,
      if (!filter.showsAll) list.path: filter,
    },
  );

  /// With everything set for [from] moved to [to], after a rename.
  VaultSettings movedList(ListRef from, ListRef to) {
    final moved = withFilter(
      from,
      ItemFilter.all,
    ).withFilter(to, filterFor(from));
    return defaultList == from ? moved.copyWith(defaultList: to) : moved;
  }

  /// With nothing set for [list] any more, after it was deleted. The Inbox
  /// takes over as the default if it was.
  VaultSettings withoutList(ListRef list) {
    final without = withFilter(list, ItemFilter.all);
    return defaultList == list
        ? without.copyWith(defaultList: ListRef.inbox)
        : without;
  }

  @override
  bool operator ==(Object other) =>
      other is VaultSettings &&
      other.defaultList == defaultList &&
      mapEquals(other.filters, filters);

  @override
  int get hashCode => Object.hash(
    defaultList,
    Object.hashAllUnordered(
      filters.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );

  @override
  String toString() =>
      'VaultSettings(defaultList: $defaultList, filters: $filters)';
}

/// Reads and writes a vault's list settings, kept in `.tick/lists.json`.
/// (Other sections of the vault's settings get files of their own, such as
/// `.tick/app.json`; `.tick/settings.json` holds the layout version, see
/// [VaultLayout].)
///
/// ```json
/// {
///   "defaultList": "Tick/Lists/Groceries.md",
///   "lists": {
///     "Tick/Lists/Groceries.md": {"filter": {"done": "hide"}}
///   }
/// }
/// ```
class VaultSettingsRepository {
  VaultSettingsRepository(this._vault);

  final VaultRepository _vault;

  static const path = '.tick/lists.json';

  static const _defaultListKey = 'defaultList';

  /// Settings for each list, by path.
  static const _listsKey = 'lists';
  static const _filterKey = 'filter';

  /// The vault's settings. Anything missing, unreadable or pointing at a
  /// list that no longer exists falls back to its default.
  Future<VaultSettings> read() async {
    final json = await readTickJson(_vault, path);
    final listPath = json[_defaultListKey];

    var defaultList = ListRef.inbox;
    if (listPath is String && await _vault.exists(listPath)) {
      defaultList = ListRef.fromPath(listPath);
    }

    // a list deleted outside Tick leaves its entry behind; it does no harm,
    // and comes back into use if the list does
    final filters = <String, ItemFilter>{};
    if (json[_listsKey] case final Map<String, Object?> lists) {
      for (final MapEntry(:key, :value) in lists.entries) {
        if (value is! Map<String, Object?>) continue;
        final filter = ItemFilter.fromJson(value[_filterKey]);
        if (!filter.showsAll) filters[key] = filter;
      }
    }
    return VaultSettings(defaultList: defaultList, filters: filters);
  }

  /// Saves [settings], keeping any other keys already in the file, for the
  /// vault and for each list.
  Future<void> write(VaultSettings settings) async {
    final json = await readTickJson(_vault, path)
      ..[_defaultListKey] = settings.defaultList.path;

    final lists = <String, Object?>{};
    if (json[_listsKey] case final Map<String, Object?> saved) {
      for (final MapEntry(:key, :value) in saved.entries) {
        if (value is! Map<String, Object?>) continue;
        final rest = {...value}..remove(_filterKey);
        if (rest.isNotEmpty) lists[key] = rest;
      }
    }
    for (final MapEntry(:key, :value) in settings.filters.entries) {
      lists[key] = {
        ...?(lists[key] as Map<String, Object?>?),
        _filterKey: value.toJson(),
      };
    }
    if (lists.isEmpty) {
      json.remove(_listsKey);
    } else {
      json[_listsKey] = lists;
    }

    await writeTickJson(_vault, path, json);
  }
}
