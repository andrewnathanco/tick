import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/screens/list_picker/list_picker_sheet.dart';
import 'package:tick/screens/settings/delete_vault_sheet.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// Opens the app's settings in a bottom sheet.
Future<void> showSettingsSheet(BuildContext context) =>
    showAppSheet(context, title: 'Settings', child: const SettingsSheet());

/// The body of the settings sheet.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        SettingsSection(
          title: 'Vault',
          children: [
            SettingsTile(
              icon: Icons.swap_horiz,
              label: 'Switch vault',
              onTap: () {
                final app = context.read<AppCubit>();
                Navigator.of(context).pop(); // close the sheet
                app.clearVault(); // back to the vault picker
              },
            ),
          ],
        ),
        SettingsSection(
          title: 'Lists',
          children: [
            BlocBuilder<VaultSettingsCubit, VaultSettings?>(
              builder: (context, settings) {
                final list = settings?.defaultList ?? ListRef.inbox;
                return SettingsTile(
                  icon: Icons.home_outlined,
                  label: 'Default list',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      Text(
                        list.name,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                    ],
                  ),
                  onTap: () => _pickDefaultList(context, list),
                );
              },
            ),
          ],
        ),
        // placeholders: these don't do anything yet
        const SettingsSection(
          title: 'Command pad',
          children: [
            SettingsTile(icon: Icons.grid_view, label: 'Commands'),
            SettingsTile(icon: Icons.timer_outlined, label: 'Hold timings'),
          ],
        ),
        SettingsSection(
          title: 'Danger zone',
          children: [
            SettingsTile(
              icon: Icons.delete_forever_outlined,
              label: 'Delete vault',
              destructive: true,
              onTap: () => _deleteVault(context),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickDefaultList(BuildContext context, ListRef current) async {
    final settings = context.read<VaultSettingsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showListPicker(context, current: current);
    if (picked == null || picked == current) return;
    if (!await settings.setDefaultList(picked)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Couldn\'t save the default list')),
      );
    }
  }

  Future<void> _deleteVault(BuildContext context) async {
    final app = context.read<AppCubit>();
    final vaults = context.read<VaultsRepository>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final vault = app.state.vault;
    if (vault == null) return;

    if (!await showDeleteVaultSheet(context, vault)) return;

    navigator.pop(); // close settings
    app.clearVault(); // leave the vault before its files go
    try {
      await vaults.delete(vault);
      messenger.showSnackBar(
        SnackBar(content: Text('Deleted "${vault.name}"')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Couldn\'t delete "${vault.name}": $error')),
      );
    }
  }
}
