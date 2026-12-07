part of '../command_action.dart';

/// Picks the list at [listPath] for the pad's next layer, which shows what
/// can be done to it (open it, add to it). Letting go without picking one
/// opens it.
class SelectListAction extends CommandAction {
  const SelectListAction(this.listPath);

  /// Names this kind of action when picking one.
  static const label = 'Pick a list';
  static const kindIcon = Icons.ads_click;

  @override
  final String listPath;

  @override
  String get description => 'Pick ${ListRef.fromPath(listPath).name}';

  @override
  IconData get icon => kindIcon;

  @override
  PadTarget get target => ListTarget(listPath);

  @override
  SelectListAction withListPath(String path) => SelectListAction(path);

  @override
  bool operator ==(Object other) =>
      other is SelectListAction && other.listPath == listPath;

  @override
  int get hashCode => Object.hash(SelectListAction, listPath);
}
