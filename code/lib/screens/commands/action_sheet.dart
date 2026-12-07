import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/list_picker/list_picker_sheet.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// Picks what a command does: the kind of action, then its list. Returns
/// the action, or null if nothing was picked.
Future<CommandAction?> showActionSheet(
  BuildContext context, {
  CommandAction? current,
}) => showAppSheet<CommandAction>(
  context,
  title: 'Action',
  child: _ActionChoices(current: current),
);

class _ActionChoices extends StatelessWidget {
  const _ActionChoices({this.current});

  final CommandAction? current;

  /// Picks the list for an action, starting on the one it has now.
  Future<void> _pickList(
    BuildContext context,
    CommandAction Function(String path) action,
  ) async {
    final navigator = Navigator.of(context);
    final picked = await showListPicker(
      context,
      current: current?.listPath == null
          ? ListRef.inbox
          : ListRef.fromPath(current!.listPath!),
    );
    if (picked != null) navigator.pop(action(picked.path));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget? tick(bool selected) => selected
        ? Icon(Icons.check, color: colors.primary)
        : Icon(Icons.chevron_right, color: colors.onSurfaceVariant);

    return SettingsSection(
      children: [
        SettingsTile(
          icon: SelectListAction.kindIcon,
          label: SelectListAction.label,
          trailing: tick(current is SelectListAction),
          onTap: () => _pickList(context, SelectListAction.new),
        ),
        SettingsTile(
          icon: OpenListAction.kindIcon,
          label: OpenListAction.label,
          trailing: tick(current is OpenListAction),
          onTap: () => _pickList(context, OpenListAction.new),
        ),
        SettingsTile(
          icon: AddToListAction.kindIcon,
          label: AddToListAction.label,
          trailing: tick(current is AddToListAction),
          onTap: () => _pickList(context, AddToListAction.new),
        ),
        SettingsTile(
          icon: CreateListAction.kindIcon,
          label: CreateListAction.label,
          trailing: current is CreateListAction
              ? Icon(Icons.check, color: colors.primary)
              : null,
          onTap: () => Navigator.of(context).pop(const CreateListAction()),
        ),
      ],
    );
  }
}
