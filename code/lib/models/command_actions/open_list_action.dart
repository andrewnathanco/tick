part of '../command_action.dart';

/// Shows the list at [listPath] on the home screen.
class OpenListAction extends CommandAction {
  const OpenListAction(this.listPath);

  /// Names this kind of action when picking one.
  static const label = 'Open a list';
  static const kindIcon = Icons.list_alt;

  @override
  final String listPath;

  @override
  String get description => 'Open ${ListRef.fromPath(listPath).name}';

  @override
  IconData get icon => kindIcon;

  @override
  OpenListAction withListPath(String path) => OpenListAction(path);

  @override
  bool operator ==(Object other) =>
      other is OpenListAction && other.listPath == listPath;

  @override
  int get hashCode => Object.hash(OpenListAction, listPath);
}
