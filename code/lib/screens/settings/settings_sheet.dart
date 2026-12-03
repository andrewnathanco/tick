import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/components/sized_tab_view.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/screens/commands/commands_sheet.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/list_picker/list_picker_sheet.dart';
import 'package:tick/screens/settings/delete_list_sheet.dart';
import 'package:tick/screens/settings/delete_vault_sheet.dart';
import 'package:tick/screens/settings/pad_feel_sheet.dart';
import 'package:tick/screens/settings/rename_list_sheet.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// A change to the list settings were opened for: the list to show now
/// (renamed, or another after a delete) and a message saying what happened.
typedef ListChange = ({ListRef show, String message});

/// Opens settings in a bottom sheet, on the tab for [list] (the list
/// showing). Returns a [ListChange] if the list was renamed or deleted.
Future<ListChange?> showSettingsSheet(
  BuildContext context, {
  required ListRef list,
}) => showAppSheet<ListChange>(
  context,
  title: 'Settings',
  padding: EdgeInsets.zero, // the tab bar spans the sheet
  child: SettingsSheet(list: list),
);

/// The body of the settings sheet: a tab for [list]'s settings and one for
/// the whole app.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, required this.list});

  final ListRef list;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  static const _tabPadding = EdgeInsets.fromLTRB(16, 0, 16, 24);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: widget.list.name),
            const Tab(text: 'App'),
          ],
        ),
        // swipeable, and only as tall as the tab showing
        SizedTabView(
          controller: _tabs,
          children: [
            Padding(
              padding: _tabPadding,
              child: ListSettings(list: widget.list),
            ),
            const Padding(padding: _tabPadding, child: AppSettings()),
          ],
        ),
      ],
    );
  }
}

/// Settings for one list.
class ListSettings extends StatelessWidget {
  const ListSettings({super.key, required this.list});

  final ListRef list;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSection(
          children: [
            BlocBuilder<VaultSettingsCubit, VaultSettings?>(
              builder: (context, settings) {
                final isDefault =
                    (settings?.defaultList ?? ListRef.inbox) == list;
                // there's always a default: turning it off hands it back to
                // the Inbox, so the Inbox's own switch can't be turned off
                final canChange = !(isDefault && list.isInbox);
                void toggle() =>
                    _setDefault(context, isDefault ? ListRef.inbox : list);

                return SettingsTile(
                  icon: Icons.home_outlined,
                  label: 'Default list',
                  trailing: Switch(
                    value: isDefault,
                    onChanged: canChange ? (_) => toggle() : null,
                  ),
                  onTap: canChange ? toggle : null,
                );
              },
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Text(
            'Tick opens on the default list.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        // the Inbox is always there, as it's where things land by default
        if (!list.isInbox)
          SettingsSection(
            children: [
              SettingsTile(
                icon: Icons.edit_outlined,
                label: 'Rename',
                onTap: () => _rename(context),
              ),
              SettingsTile(
                icon: Icons.delete_outline,
                label: 'Delete list',
                destructive: true,
                onTap: () => _delete(context),
              ),
            ],
          ),
      ],
    );
  }

  Future<void> _rename(BuildContext context) async {
    final navigator = Navigator.of(context);
    final settings = context.read<VaultSettingsCubit>();
    final commands = context.read<CommandsCubit>();

    final renamed = await showRenameListSheet(context, list);
    if (renamed == null || renamed == list) return;

    // the default is saved by path, so it follows the list to its new name
    if (settings.state?.defaultList == list) {
      await settings.setDefaultList(renamed);
    }
    // and so are commands' lists
    try {
      await commands.moveList(list.path, renamed.path);
    } catch (_) {
      // the list is renamed regardless; its commands report it missing
    }
    navigator.pop<ListChange>((
      show: renamed,
      message: 'Renamed to "${renamed.name}"',
    ));
  }

  Future<void> _delete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final settings = context.read<VaultSettingsCubit>();
    final lists = context.read<ListsRepository>();
    final commands = context.read<CommandsCubit>();
    final using = commands.usingList(list.path);

    if (!await showDeleteListSheet(context, list, commands: using)) return;

    // commands first, so none is ever left pointing at a deleted list
    final before = commands.state;
    try {
      await commands.deleteAll(using);
      await lists.deleteList(list);
    } catch (_) {
      if (commands.state != before) {
        try {
          await commands.replaceAll(before); // the list is still there
        } catch (_) {}
      }
      messenger.showSnackBar(
        SnackBar(content: Text('Couldn\'t delete "${list.name}"')),
      );
      return;
    }

    if (settings.state?.defaultList == list) {
      await settings.setDefaultList(ListRef.inbox);
    }
    navigator.pop<ListChange>((
      show: settings.state?.defaultList ?? ListRef.inbox,
      message: switch (using.length) {
        0 => 'Deleted "${list.name}"',
        1 => 'Deleted "${list.name}" and 1 command',
        final count => 'Deleted "${list.name}" and $count commands',
      },
    ));
  }

  Future<void> _setDefault(BuildContext context, ListRef list) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await context.read<VaultSettingsCubit>().setDefaultList(list)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Couldn\'t save the default list')),
      );
    }
  }
}

/// Settings for the whole app and the open vault.
class AppSettings extends StatelessWidget {
  const AppSettings({super.key});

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
