import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/theme_mode_cubit.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/screens/commands/commands_sheet.dart';
import 'package:tick/screens/list_picker/list_picker_sheet.dart';
import 'package:tick/screens/settings/app_settings/colors_sheet.dart';
import 'package:tick/screens/settings/app_settings/delete_vault_sheet.dart';
import 'package:tick/screens/settings/app_settings/pad_feel_sheet.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// Settings for the whole app and the open vault.
class AppSettings extends StatelessWidget {
  const AppSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        SettingsSection(
          title: 'Appearance',
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.brightness_auto_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                ],
                selected: {context.watch<ThemeModeCubit>().state},
                showSelectedIcon: false,
                onSelectionChanged: (modes) =>
                    _setThemeMode(context, modes.single),
              ),
            ),
            SettingsTile(
              icon: Icons.palette_outlined,
              label: 'Colors',
              onTap: () => showColorsSheet(context),
            ),
          ],
        ),
        const SettingsHint(
          'Light or dark is set on this device. Colors are saved in this '
          'vault.',
        ),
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
        SettingsSection(
          title: 'Command pad',
          children: [
            SettingsTile(
              icon: Icons.grid_view,
              label: 'Commands',
              onTap: () => showCommandsSheet(context),
            ),
            SettingsTile(
              icon: Icons.tune,
              label: 'Pad feel',
              onTap: () => showPadFeelSheet(context),
            ),
          ],
        ),
        const SettingsHint(
          'Pad feel is saved on this device, and applies to every vault.',
        ),
        // a linked folder is only taken off Tick's list: its files are
        // someone else's (Obsidian's, say), so Tick never deletes them
        if (context.select((AppCubit app) => app.state.vault?.isLinked) ??
            false)
          SettingsSection(
            children: [
              SettingsTile(
                icon: Icons.link_off,
                label: 'Remove from Tick',
                onTap: () => _unlinkVault(context),
              ),
            ],
          )
        else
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

  Future<void> _setThemeMode(BuildContext context, ThemeMode mode) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await context.read<ThemeModeCubit>().setMode(mode)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Couldn\'t save. It applies until Tick restarts.'),
        ),
      );
    }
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

  /// Takes the linked vault off Tick's list. Its folder stays untouched.
  Future<void> _unlinkVault(BuildContext context) async {
    final app = context.read<AppCubit>();
    final vaults = context.read<VaultsRepository>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final vault = app.state.vault;
    if (vault == null) return;

    navigator.pop(); // close settings
    try {
      // before leaving, so the vault picker no longer lists it
      await vaults.delete(vault);
      app.clearVault();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Removed "${vault.name}". Its files are still in the folder.',
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Couldn\'t remove "${vault.name}": $error')),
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
