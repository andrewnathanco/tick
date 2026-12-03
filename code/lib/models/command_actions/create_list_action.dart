part of '../command_action.dart';

/// Asks for a name, creates a list with it, and shows it.
class CreateListAction extends CommandAction {
  const CreateListAction();

  /// Names this kind of action when picking one.
  static const label = 'Create a new list';
  static const kindIcon = Icons.playlist_add;

  @override
  String get description => label;

  @override
  IconData get icon => kindIcon;

  @override
  String? get listPath => null;

  @override
  CreateListAction withListPath(String path) => this;

  @override
  bool operator ==(Object other) => other is CreateListAction;

  @override
  int get hashCode => (CreateListAction).hashCode;
}
