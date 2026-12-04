import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/models/item_filter.dart';

/// The open vault's settings. Null while loading.
class VaultSettingsCubit extends Cubit<VaultSettings?> {
  VaultSettingsCubit(this._settings) : super(null);

  final VaultSettingsRepository _settings;

  VaultSettings get _current => state ?? const VaultSettings();

  Future<void> load() async {
    try {
      emit(await _settings.read());
    } catch (_) {
      emit(const VaultSettings()); // open the vault with defaults regardless
    }
  }

  // Each change returns whether it was saved; if not, the settings are
  // left as they were.

  /// Makes [list] the one the app opens on.
  Future<bool> setDefaultList(ListRef list) =>
      _save(_current.copyWith(defaultList: list));

  /// Sets which of [list]'s items show.
  Future<bool> setFilter(ListRef list, ItemFilter filter) =>
      _save(_current.withFilter(list, filter));

  /// Moves [from]'s settings (default, filter) to [to], after a rename:
  /// they're saved by path.
  Future<bool> moveList(ListRef from, ListRef to) =>
      _save(_current.movedList(from, to));

  /// Forgets [list]'s settings, after it was deleted. The Inbox takes over
  /// as the default if it was.
  Future<bool> forgetList(ListRef list) => _save(_current.withoutList(list));

  Future<bool> _save(VaultSettings updated) async {
    try {
      await _settings.write(updated);
    } catch (_) {
      return false;
    }
    emit(updated);
    return true;
  }
}
