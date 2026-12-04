import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_repository.dart';

/// Settings that belong to one vault, so they follow it between devices.
/// A list's own settings are in its frontmatter instead (see
/// `ListOptions`).
class VaultSettings {
  const VaultSettings({this.defaultList = ListRef.inbox});

  /// The list the app opens on.
  final ListRef defaultList;

  VaultSettings copyWith({ListRef? defaultList}) =>
      VaultSettings(defaultList: defaultList ?? this.defaultList);

  /// With [to] as the default if [from] was, after a rename.
  VaultSettings movedList(ListRef from, ListRef to) =>
      defaultList == from ? copyWith(defaultList: to) : this;

  /// With the Inbox as the default if [list] was, after it was deleted.
  VaultSettings withoutList(ListRef list) =>
      defaultList == list ? copyWith(defaultList: ListRef.inbox) : this;

  @override
  bool operator ==(Object other) =>
      other is VaultSettings && other.defaultList == defaultList;

  @override
  int get hashCode => defaultList.hashCode;

  @override
  String toString() => 'VaultSettings(defaultList: $defaultList)';
}

/// Reads and writes a vault's list settings, kept in `.tick/lists.json`:
///
/// ```json
/// {"defaultList": "Tick/Lists/Groceries.md"}
/// ```
///
/// (Other sections of the vault's settings get files of their own, such as
/// `.tick/app.json`; `.tick/settings.json` holds the layout version, see
/// [VaultLayout].)
class VaultSettingsRepository {
  VaultSettingsRepository(this._vault);

  final VaultRepository _vault;

  static const path = '.tick/lists.json';

  static const _defaultListKey = 'defaultList';

  /// The vault's settings. Anything missing, unreadable or pointing at a
  /// list that no longer exists falls back to its default.
  Future<VaultSettings> read() async {
    final json = await readTickJson(_vault, path);
    final listPath = json[_defaultListKey];

    var defaultList = ListRef.inbox;
    if (listPath is String && await _vault.exists(listPath)) {
      defaultList = ListRef.fromPath(listPath);
    }
    return VaultSettings(defaultList: defaultList);
  }

  /// Saves [settings], keeping any other keys already in the file.
  Future<void> write(VaultSettings settings) async {
    final json = await readTickJson(_vault, path)
      ..[_defaultListKey] = settings.defaultList.path;
    await writeTickJson(_vault, path, json);
  }
}
