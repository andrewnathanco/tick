import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';

/// Asks for a new store's name. Returns it, or null if dismissed.
Future<String?> showCreateStoreSheet(BuildContext context) =>
    showAppSheet(context, title: 'New store', child: const _CreateStoreForm());

class _CreateStoreForm extends StatefulWidget {
  const _CreateStoreForm();

  @override
  State<_CreateStoreForm> createState() => _CreateStoreFormState();
}

class _CreateStoreFormState extends State<_CreateStoreForm> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 16,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Name',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => _submit(),
        ),
        ListenableBuilder(
          listenable: _name,
          builder: (context, _) => AppButton(
            label: 'Create',
            fullWidth: true,
            onPressed: _name.text.trim().isEmpty ? null : _submit,
          ),
        ),
      ],
    );
  }
}
