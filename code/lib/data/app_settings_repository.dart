import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_repository.dart';
import 'package:tick/theme/tick_palette.dart';

/// Reads and writes a vault's app settings, kept in `.tick/app.json`, so
/// they follow the vault between devices. For now, its colors:
///
/// ```json
/// {"theme": {"seed": "#673AB7", "light": {"primary": "#3D5AFE"}}}
/// ```
///
/// Whether Tick is light or dark is set per device instead (see
/// `DeviceSettingsRepository.readThemeMode`).
class AppSettingsRepository {
  AppSettingsRepository(this._vault);

  final VaultRepository _vault;

  static const path = '.tick/app.json';
  static const _themeKey = 'theme';

  /// The vault's colors: the default palette if none were saved.
  Future<TickPalette> readPalette() async =>
      TickPalette.fromJson((await readTickJson(_vault, path))[_themeKey]);

  /// Saves [palette], keeping anything else in the file. The default
  /// palette takes the colors out of the file.
  Future<void> writePalette(TickPalette palette) async {
    final json = await readTickJson(_vault, path);
    if (palette == const TickPalette()) {
      json.remove(_themeKey);
    } else {
      json[_themeKey] = palette.toJson();
    }
    await writeTickJson(_vault, path, json);
  }
}
