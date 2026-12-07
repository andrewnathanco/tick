import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/app_settings_repository.dart';
import 'package:tick/theme/tick_palette.dart';

/// The open vault's colors. The default palette until they've loaded.
class PaletteCubit extends Cubit<TickPalette> {
  PaletteCubit(this._settings) : super(const TickPalette());

  final AppSettingsRepository _settings;

  Future<void> load() async {
    try {
      emit(await _settings.readPalette());
    } catch (_) {
      // unreadable: keep what's showing
    }
  }

  /// Uses [palette] straight away, and saves it. Returns whether it was
  /// saved; it applies either way, until the vault is opened again.
  Future<bool> setPalette(TickPalette palette) async {
    emit(palette);
    try {
      await _settings.writePalette(palette);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Back to Tick's own colors.
  Future<bool> reset() => setPalette(const TickPalette());
}
