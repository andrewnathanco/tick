import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/models/vault.dart';

part 'app_state.dart';

class AppCubit extends Cubit<AppState> {
  /// Starts with [vault] open, or the vault picker when null. Each vault
  /// opened is saved to [device], to open again next launch.
  AppCubit({Vault? vault, this._device}) : super(AppState(vault: vault));

  final DeviceSettingsRepository? _device;

  Future<void> selectVault(Vault vault) async {
    emit(AppState(vault: vault));
    try {
      await _device?.writeLastVault(vault.id);
    } catch (_) {
      // not remembered: next launch starts as if it was never opened
    }
  }

  void clearVault() => emit(const AppState());
}
