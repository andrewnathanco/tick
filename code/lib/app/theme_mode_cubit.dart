import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:tick/data/device_settings_repository.dart';

/// Whether Tick is light, dark or follows the system, on this device.
/// Loaded before the app starts, so it never opens in the wrong one.
class ThemeModeCubit extends Cubit<ThemeMode> {
  ThemeModeCubit(this._settings) : super(ThemeMode.system);

  final DeviceSettingsRepository _settings;

  Future<void> load() async {
    try {
      emit(await _settings.readThemeMode());
    } catch (_) {
      // unreadable: follow the system
    }
  }

  /// Uses [mode] straight away, and saves it. Returns whether it was saved;
  /// it applies either way, until restart.
  Future<bool> setMode(ThemeMode mode) async {
    emit(mode);
    try {
      await _settings.writeThemeMode(mode);
      return true;
    } catch (_) {
      return false;
    }
  }
}
