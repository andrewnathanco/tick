import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:tick/models/pad_feel.dart';
import 'package:tick/models/vault.dart';

/// Settings for this device, whichever vault is open (such as how the pad
/// feels, which depends on the hand and the screen). Kept in a JSON file in
/// the app's own folder, outside every vault:
///
/// ```json
/// {
///   "pad": {
///     "dot": {"selectMs": 10, "layerMs": 400, "editMs": 1000},
///     "button": {"quickMs": 30, "holdMs": 500}
///   },
///   "themeMode": "dark",
///   "lastVault": "Personal",
///   "linkedVaults": [
///     {"id": "linked:3f9c…", "name": "Notes", "bookmark": "…"}
///   ]
/// }
/// ```
class DeviceSettingsRepository {
  DeviceSettingsRepository(this._file);

  final File _file;

  /// The last save, so the next waits its turn and two at once can't lose
  /// either's change. Null until the first.
  Future<void>? _saving;

  /// The saved pad feel. Anything missing, out of range or unreadable falls
  /// back to the default.
  Future<PadFeel> readPadFeel() async {
    final pad = (await _readJson())['pad'];
    if (pad is! Map) return const PadFeel();

    /// The milliseconds under [key] in [section] of the pad's settings.
    Duration? ms(String section, String key) => switch (pad[section]) {
      final Map values => switch (values[key]) {
        final int value => Duration(milliseconds: value),
        _ => null,
      },
      _ => null,
    };
    return PadFeel(
      dot: const DotFeel().copyWith(
        select: ms('dot', 'selectMs'),
        layer: ms('dot', 'layerMs'),
        edit: ms('dot', 'editMs'),
      ),
      button: const ButtonFeel().copyWith(
        quick: ms('button', 'quickMs'),
        hold: ms('button', 'holdMs'),
      ),
    ).clamped();
  }

  /// Saves [feel], keeping any other settings already in the file.
  Future<void> writePadFeel(PadFeel feel) => _update(
    (json) => json['pad'] = {
      'dot': {
        'selectMs': feel.dot.select.inMilliseconds,
        'layerMs': feel.dot.layer.inMilliseconds,
        'editMs': feel.dot.edit.inMilliseconds,
      },
      'button': {
        'quickMs': feel.button.quick.inMilliseconds,
        'holdMs': feel.button.hold.inMilliseconds,
      },
    },
  );

  /// Light, dark, or following the system (the default, also for anything
  /// not understood).
  Future<ThemeMode> readThemeMode() async =>
      switch ((await _readJson())['themeMode']) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  /// Saves [mode], keeping any other settings already in the file.
  Future<void> writeThemeMode(ThemeMode mode) =>
      _update((json) => json['themeMode'] = mode.name);

  /// The id of the vault open last time, if it was saved.
  Future<String?> readLastVault() async =>
      switch ((await _readJson())['lastVault']) {
        final String id when id.isNotEmpty => id,
        _ => null,
      };

  /// Saves [id] as the vault to open next launch.
  Future<void> writeLastVault(String id) =>
      _update((json) => json['lastVault'] = id);

  /// The folders elsewhere opened as vaults on this device, in the order
  /// they were added. Broken entries are left out.
  Future<List<Vault>> readLinkedVaults() async {
    final entries = (await _readJson())['linkedVaults'];
    if (entries is! List) return const [];
    return [
      for (final entry in entries)
        if (entry case {
          'id': final String id,
          'name': final String name,
          'bookmark': final String bookmark,
        })
          Vault(id: id, name: name, bookmark: bookmark),
    ];
  }

  Future<void> writeLinkedVaults(List<Vault> vaults) => _update(
    (json) => json['linkedVaults'] = [
      for (final vault in vaults)
        if (vault.bookmark case final bookmark?)
          {'id': vault.id, 'name': vault.name, 'bookmark': bookmark},
    ],
  );

  /// Reads the file, applies [change], and saves it whole, after any save
  /// already under way.
  Future<void> _update(void Function(Map<String, Object?> json) change) {
    Future<void> save() async {
      final json = await _readJson();
      change(json);
      await _write(json);
    }

    final previous = _saving;
    // after the last save, whether or not it worked
    final saved = previous == null
        ? save()
        : previous.then((_) => save(), onError: (Object _) => save());
    _saving = saved;
    return saved;
  }

  Future<void> _write(Map<String, Object?> json) async {
    await _file.parent.create(recursive: true);
    // written whole, then swapped in, so a crash never leaves half a file
    final temp = File('${_file.path}.tmp');
    await temp.writeAsString(
      '${const JsonEncoder.withIndent('  ').convert(json)}\n',
      flush: true,
    );
    await temp.rename(_file.path);
  }

  Future<Map<String, Object?>> _readJson() async {
    if (!await _file.exists()) return {};
    try {
      final json = jsonDecode(await _file.readAsString());
      if (json is Map<String, Object?>) return json;
    } on FormatException {
      // broken: start over rather than fail to open
    }
    return {};
  }
}
