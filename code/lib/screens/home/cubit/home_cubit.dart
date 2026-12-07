import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/widgets/pad_result.dart';
import 'package:tick/screens/settings/settings_tab.dart';
import 'package:tick/screens/settings/list_settings/list_settings.dart'
    show ListChange;

part 'home_state.dart';

/// What the home screen shows, and what each tap, command and change on it
/// leads to.
///
/// Opening sheets and showing messages needs the screen, so those come out
/// as a [HomeState.effect] for it to carry out. It reports back what a sheet
/// returned (a list picked, a command saved) through the methods here, then
/// clears the effect with [effectHandled].
class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required this._lists,
    required this._commands,
    required VaultSettingsCubit settings,
  }) : _settings = settings,
       super(HomeState(showing: settings.state?.defaultList ?? ListRef.inbox));

  final ListsRepository _lists;
  final CommandsCubit _commands;
  final VaultSettingsCubit _settings;

  @override
  void emit(HomeState state) {
    if (!isClosed) super.emit(state);
  }

  void _effect(HomeEffect effect) => emit(state.copyWith(effect: effect));

  void _message(String text) => _effect(ShowMessage(text));

  /// The effect was carried out.
  void effectHandled() {
    if (state.effect != null) emit(HomeState(showing: state.showing));
  }

  /// Shows [list].
  void show(ListRef list) {
    if (list != state.showing) emit(HomeState(showing: list));
  }

  /// Opens the list picker, as tapping the list's title does.
  void pickList() => _effect(const OpenListPicker());

  /// What the command pad reported.
  Future<void> padResult(PadResult result) async {
    switch (result) {
      case ButtonPressed(button: SystemButton.lists):
        // no hold action of its own yet: both open the picker
        _effect(const OpenListPicker());
      case ButtonPressed(button: SystemButton.settings, :final press):
        _effect(
          OpenSettingsSheet(
            tab: switch (press) {
              ButtonPress.quick => SettingsTab.list,
              ButtonPress.hold => SettingsTab.app,
            },
          ),
        );
      case OpenSearch():
        _effect(const OpenSearchSheet());
      case EditCommand(:final chain):
        final command = _commands.find(chain);
        // a chain with no command yet: offer to make one for it
        _effect(
          command == null
              ? OpenCommandSheet(chain: chain)
              : OpenCommandSheet(command: command),
        );
      case LockedIn(:final chain, picks: []):
        final command = _commands.find(chain);
        if (command == null) {
          // a chain with no command yet: offer to make one
          _effect(OpenCommandSheet(chain: chain));
        } else {
          await run(command);
        }
      case LockedIn(:final path):
        // an action picked on the chain's target
        if (_commands.actionFor(path) case final action?) {
          await runAction(action);
        }
    }
  }

  Future<void> run(Command command) async {
    switch (command.action) {
      case null:
        // saved before actions existed: open it to choose one
        _effect(OpenCommandSheet(command: command));
      case final action:
        await runAction(action);
    }
  }

  /// Does what [action] does.
  Future<void> runAction(CommandAction action) async {
    switch (action) {
      // letting go on a list picked for the next layer opens it
      case OpenListAction(:final listPath) || SelectListAction(:final listPath):
        if (await _existing(listPath) case final list?) show(list);
      case AddToListAction(:final listPath):
        if (await _existing(listPath) case final list?) {
          _effect(OpenCapture(list));
        }
      case CreateListAction():
        _effect(const OpenNewList());
    }
  }

  /// The list at [path], or null (with a message) if it was deleted outside
  /// Tick, e.g. in Obsidian. Deleting a list in Tick deletes its commands.
  Future<ListRef?> _existing(String path) async {
    final list = ListRef.fromPath(path);
    if (await _lists.hasList(path)) return list;
    _message('"${list.name}" no longer exists');
    return null;
  }

  /// A list was made from the new list sheet: show it.
  void listCreated(ListRef list) {
    emit(
      HomeState(showing: list, effect: ShowMessage('Created "${list.name}"')),
    );
  }

  /// A command was made from a chain with none.
  void commandCreated(Command command) => _message('Created "${command.name}"');

  /// A command saved before actions existed was given one.
  void commandSaved(Command command) => _message('Saved "${command.name}"');

  /// Settings deleted the list it was opened for: show [change]'s list,
  /// and say what happened.
  void listDeleted(ListChange change) {
    emit(HomeState(showing: change.show, effect: ShowMessage(change.message)));
  }

  /// The showing list's file was deleted outside Tick. Moves to the
  /// default list (or the Inbox) rather than sit on an empty list that
  /// capture would quietly make again.
  Future<void> showingGone() async {
    final gone = state.showing;
    var fallback = _settings.state?.defaultList ?? ListRef.inbox;
    // the default may be the list that went
    if (fallback == gone || !await _lists.hasList(fallback.path)) {
      fallback = ListRef.inbox;
    }
    if (state.showing != gone) return; // moved on meanwhile
    emit(
      HomeState(
        showing: fallback,
        effect: ShowMessage('"${gone.name}" was deleted'),
      ),
    );
  }
}
