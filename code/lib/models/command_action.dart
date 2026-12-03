/// What a command does when its chain is locked in.
sealed class CommandAction {
  const CommandAction();

  /// The list the action works on, if it uses one.
  String? get listPath;

  /// The same action, pointed at [path] instead (after a list is renamed).
  CommandAction withListPath(String path);
}

/// Shows the list at [listPath] on the home screen.
class OpenListAction extends CommandAction {
  const OpenListAction(this.listPath);

  @override
  final String listPath;

  @override
  OpenListAction withListPath(String path) => OpenListAction(path);

  @override
  bool operator ==(Object other) =>
      other is OpenListAction && other.listPath == listPath;

  @override
  int get hashCode => Object.hash(OpenListAction, listPath);
}

/// Opens quick capture for the list at [listPath], without leaving the list
/// showing.
class AddToListAction extends CommandAction {
  const AddToListAction(this.listPath);

  @override
  final String listPath;

  @override
  AddToListAction withListPath(String path) => AddToListAction(path);

  @override
  bool operator ==(Object other) =>
      other is AddToListAction && other.listPath == listPath;

  @override
  int get hashCode => Object.hash(AddToListAction, listPath);
}
