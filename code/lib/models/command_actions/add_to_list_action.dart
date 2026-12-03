part of '../command_action.dart';

/// Opens quick capture for the list at [listPath], without leaving the list
/// showing.
class AddToListAction extends CommandAction {
  const AddToListAction(this.listPath);

  /// Names this kind of action when picking one.
  static const label = 'Add to a list';
  static const kindIcon = Icons.add_task;

  @override
  final String listPath;

  @override
  String get description => 'Add to ${ListRef.fromPath(listPath).name}';

  @override
  IconData get icon => kindIcon;

  @override
  AddToListAction withListPath(String path) => AddToListAction(path);

  @override
  bool operator ==(Object other) =>
      other is AddToListAction && other.listPath == listPath;

  @override
  int get hashCode => Object.hash(AddToListAction, listPath);
}
