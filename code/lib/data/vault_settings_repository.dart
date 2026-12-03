import 'dart:convert';

import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_repository.dart';

/// Settings that belong to one vault, so they follow it between devices.
class VaultSettings {
  const VaultSettings({this.defaultList = ListRef.inbox});

  /// The list the app opens on.
  final ListRef defaultList;

  VaultSettings copyWith({ListRef? defaultList}) =>
      VaultSettings(defaultList: defaultList ?? this.defaultList);

  @override
  bool operator ==(Object other) =>
      other is VaultSettings && other.defaultList == defaultList;

  @override
  int get hashCode => defaultList.hashCode;
}

/// Reads and writes a vault's settings, kept in `.tick/settings.json`.
class VaultSettingsRepository {
  VaultSettingsRepository(this._vault);

  final VaultRepository _vault;

  static const path = '.tick/settings.json';

  static const _defaultListKey = 'defaultList';

  /// The vault's settings. Anything missing, unreadable or pointing at a
  /// list that no longer exists falls back to its default.
  Future<VaultSettings> read() async {
    final json = await _readJson();
    final listPath = json[_defaultListKey];

    var defaultList = ListRef.inbox;
    if (listPath is String && await _vault.exists(listPath)) {
      defaultList = ListRef.fromPath(listPath);
    }
    return VaultSettings(defaultList: defaultList);
  }

  /// Saves [settings], keeping any other keys already in the file.
  Future<void> write(VaultSettings settings) async {
    final json = await _readJson()
      ..[_defaultListKey] = settings.defaultList.path;
    await _vault.write(
      path,
      '${const JsonEncoder.withIndent('  ').convert(json)}\n',
    );
  }

  Future<Map<String, Object?>> _readJson() async {
    if (!await _vault.exists(path)) return {};
    try {
      final json = jsonDecode(await _vault.read(path));
      if (json is Map<String, Object?>) return json;
    } on FormatException {
      // a broken file: start over rather than refuse to open the vault
    }
    return {};
  }
}
