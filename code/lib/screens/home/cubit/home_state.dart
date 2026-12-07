part of 'home_cubit.dart';

class HomeState {
  const HomeState({required this.showing, this.effect});

  /// The list showing. Quick capture adds to it.
  final ListRef showing;

  /// Something for the screen to do once (open a sheet, show a message),
  /// or null. A new one replaces any not yet handled.
  final HomeEffect? effect;

  HomeState copyWith({ListRef? showing, HomeEffect? effect}) => HomeState(
    showing: showing ?? this.showing,
    effect: effect ?? this.effect,
  );
}

/// Something the home screen does once: they need it, not the cubit,
/// because they open sheets or show messages.
sealed class HomeEffect {
  const HomeEffect();
}

class ShowMessage extends HomeEffect {
  const ShowMessage(this.text);

  final String text;
}

/// Open settings on [tab].
class OpenSettingsSheet extends HomeEffect {
  const OpenSettingsSheet({this.tab = SettingsTab.list});

  final SettingsTab tab;
}

class OpenListPicker extends HomeEffect {
  const OpenListPicker();
}

class OpenSearchSheet extends HomeEffect {
  const OpenSearchSheet();
}

class OpenNewList extends HomeEffect {
  const OpenNewList();
}

/// Quick capture into [list], staying on the list showing.
class OpenCapture extends HomeEffect {
  const OpenCapture(this.list);

  final ListRef list;
}

/// The command sheet: to edit [command], or to make one for [chain].
class OpenCommandSheet extends HomeEffect {
  const OpenCommandSheet({this.command, this.chain = const []});

  final Command? command;
  final List<int> chain;
}
