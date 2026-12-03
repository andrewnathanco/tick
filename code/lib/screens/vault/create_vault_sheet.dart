import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';

/// Asks for a new vault's name. Returns it, or null if dismissed.
Future<String?> showCreateVaultSheet(BuildContext context) =>
    showAppSheet(context, title: 'New vault', child: const _CreateVaultForm());

class _CreateVaultForm extends StatefulWidget {
  const _CreateVaultForm();

  @override
  State<_CreateVaultForm> createState() => _CreateVaultFormState();
}

class _CreateVaultFormState extends State<_CreateVaultForm> {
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
