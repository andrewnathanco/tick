import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/list_picker/list_name_form.dart';

/// Asks for a name and creates an empty list with it. Returns the new list,
/// or null if the sheet was dismissed.
Future<ListRef?> showNewListSheet(BuildContext context) =>
    showAppSheet<ListRef>(
      context,
      title: 'New list',
      child: ListNameForm(
        buttonLabel: 'Create list',
        save: (lists, name) => lists.createList(name),
      ),
    );
