import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';

/// The open vault's settings. Null while loading.
class VaultSettingsCubit extends Cubit<VaultSettings?> {
  VaultSettingsCubit(this._settings) : super(null);

  final VaultSettingsRepository _settings;

  Future<void> load() async {
    try {
      emit(await _settings.read());
    } catch (_) {
      emit(const VaultSettings()); // open the vault with defaults regardless
    }
  }

  /// Makes [list] the one the app opens on. Returns whether it was saved;
  /// if not, the setting is left as it was.
  Future<bool> setDefaultList(ListRef list) async {
    final updated = (state ?? const VaultSettings()).copyWith(
      defaultList: list,
    );
    try {
      await _settings.write(updated);
    } catch (_) {
      return false;
    }
    emit(updated);
    return true;
  }
}
