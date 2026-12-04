import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/vault_layout.dart';

/// Where opening a vault is up to: its layout is checked first, and
/// upgraded if the user agrees, before anything else in it is read.
enum VaultOpening {
  checking,

  /// Up to date: its settings and lists can be read.
  ready,

  /// Laid out by an older Tick: waiting for the user to agree to upgrade.
  outOfDate,

  /// Laid out by a newer Tick: it can't be opened with this one.
  tooNew,

  upgrading,

  /// The check couldn't read the vault (a linked folder that went away,
  /// say).
  checkFailed,

  /// The upgrade stopped partway. Trying again carries on from there.
  upgradeFailed,
}

class VaultOpeningState {
  const VaultOpeningState(this.stage, {this.changes = const []});

  final VaultOpening stage;

  /// What upgrading will change, a sentence each, while it's out of date.
  final List<String> changes;

  bool get isReady => stage == VaultOpening.ready;
}

/// Checks the open vault's layout, and upgrades it when asked.
class VaultLayoutCubit extends Cubit<VaultOpeningState> {
  VaultLayoutCubit(this._layout)
    : super(const VaultOpeningState(VaultOpening.checking));

  final VaultLayout _layout;

  @override
  void emit(VaultOpeningState state) {
    if (!isClosed) super.emit(state);
  }

  void _at(VaultOpening stage, {List<String>? changes}) =>
      emit(VaultOpeningState(stage, changes: changes ?? state.changes));

  Future<void> check() async {
    if (state.stage != VaultOpening.checking) _at(VaultOpening.checking);
    try {
      switch (await _layout.check()) {
        case VaultLayoutStatus.upToDate:
          _at(VaultOpening.ready, changes: const []);
        case VaultLayoutStatus.outOfDate:
          _at(VaultOpening.outOfDate, changes: await _layout.changes());
        case VaultLayoutStatus.tooNew:
          _at(VaultOpening.tooNew);
      }
    } catch (_) {
      _at(VaultOpening.checkFailed);
    }
  }

  Future<void> upgrade() async {
    _at(VaultOpening.upgrading);
    try {
      await _layout.upgrade();
      _at(VaultOpening.ready, changes: const []);
    } catch (_) {
      _at(VaultOpening.upgradeFailed);
    }
  }
}
