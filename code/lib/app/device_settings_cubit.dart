import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/models/pad_feel.dart';

/// This device's settings, the same for every vault. Loaded before the app
/// starts, so the pad never starts with the wrong timings.
class DeviceSettingsCubit extends Cubit<PadFeel> {
  DeviceSettingsCubit(this._settings, [super.initial = const PadFeel()]);

  final DeviceSettingsRepository _settings;

  Future<void> load() async {
    try {
      emit(await _settings.readPadFeel());
    } catch (_) {
      // unreadable: keep the defaults
    }
  }

  /// Uses [feel] (brought within range) straight away, and saves it.
  /// Returns whether it was saved; it applies either way, until restart.
  Future<bool> setPadFeel(PadFeel feel) async {
    final clamped = feel.clamped();
    emit(clamped);
    try {
      await _settings.writePadFeel(clamped);
      return true;
    } catch (_) {
      return false;
    }
  }
}
