import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/models/vault.dart';

/// Warns that deleting [vault] can't be undone, and asks for its name to be
/// typed before allowing it. Returns true if the user confirmed.
Future<bool> showDeleteVaultSheet(BuildContext context, Vault vault) async {
  final confirmed = await showAppSheet<bool>(
    context,
    title: 'Delete vault',
    child: _DeleteVaultForm(vault: vault),
  );
  return confirmed ?? false;
}

class _DeleteVaultForm extends StatefulWidget {
  const _DeleteVaultForm({required this.vault});

  final Vault vault;

  @override
  State<_DeleteVaultForm> createState() => _DeleteVaultFormState();
}

class _DeleteVaultFormState extends State<_DeleteVaultForm> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  /// Exact match, including capitals, so it's never confirmed by accident.
  bool get _matches => _typed.text == widget.vault.name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = widget.vault.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.errorContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Icon(Icons.warning_amber_rounded, color: colors.onErrorContainer),
              Expanded(
                child: Text(
                  'This permanently deletes "$name" and every list in it from '
                  'this device. This can\'t be undone.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        Text.rich(
          TextSpan(
            text: 'To confirm, type ',
            children: [
              TextSpan(
                text: name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const TextSpan(text: ' below.'),
            ],
          ),
          style: theme.textTheme.bodyMedium,
        ),
        TextField(
          controller: _typed,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            hintText: name,
            border: const OutlineInputBorder(),
          ),
        ),
        ListenableBuilder(
          listenable: _typed,
          builder: (context, _) => AppButton(
            label: 'Delete vault',
            icon: Icons.delete_forever_outlined,
            variant: AppButtonVariant.destructive,
            fullWidth: true,
            onPressed: _matches ? () => Navigator.of(context).pop(true) : null,
          ),
        ),
      ],
    );
  }
}
