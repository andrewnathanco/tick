import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/list_picker/list_name_form.dart';

/// Asks for a new name for [list] and renames it. Returns the renamed list,
/// or null if it was left as it was.
Future<ListRef?> showRenameListSheet(BuildContext context, ListRef list) =>
    showAppSheet<ListRef>(
      context,
      title: 'Rename list',
      child: ListNameForm(
        renaming: list,
        buttonLabel: 'Rename',
        save: (lists, name) => lists.renameList(list, name),
      ),
    );
