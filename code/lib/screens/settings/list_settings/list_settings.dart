import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/components/symbol_picker.dart';
import 'package:tick/components/symbol_view.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/models/list_options.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/settings/list_settings/delete_list_sheet.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// What to show after the list settings were opened for was deleted: the
/// list to show now and a message saying what happened.
typedef ListChange = ({ListRef show, String message});

/// Settings for one list.
class ListSettings extends StatelessWidget {
  const ListSettings({super.key, required this.list, required this.onRenamed});

  final ListRef list;

  /// Called with the list under its new name, once renamed. Settings stay
  /// open.
  final ValueChanged<ListRef> onRenamed;

  @override
  Widget build(BuildContext context) {
    // the icon and hide done are saved in the list's own file, so they're
    // read and written through a ListCubit of its own; a fresh one for the
    // new file once renamed
    return BlocProvider(
      key: ValueKey(list.path),
      create: (context) =>
          ListCubit(context.read<ListsRepository>(), list.path)..load(),
      child: _buildSettings(context),
    );
  }

  Widget _buildSettings(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: _NameField(
            // a fresh field for the new name once renamed
            key: ValueKey(list.path),
            list: list,
            onRename: (name) => _rename(context, name),
          ),
        ),
        _IconSection(list: list),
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
        const SettingsHint('Tick opens on the default list.'),
        const _HideDoneSection(),
        const SettingsHint('Items you tick off stay until you leave the list.'),
        // the Inbox is always there, as it's where things land by default
        if (!list.isInbox)
          SettingsSection(
            children: [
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

  /// Renames the list to [name], and reports it with [onRenamed]. Throws
  /// if the rename fails, for the field to say so.
  Future<void> _rename(BuildContext context, String name) async {
    final settings = context.read<VaultSettingsCubit>();
    final commands = context.read<CommandsCubit>();

    final renamed = await context.read<ListsRepository>().renameList(
      list,
      name,
    );

    // the default and filter are saved by path, so they follow the list to
    // its new name
    await settings.moveList(list, renamed);
    // and so are commands' lists
    try {
      await commands.moveList(list.path, renamed.path);
    } catch (_) {
      // the list is renamed regardless; its commands report it missing
    }
    onRenamed(renamed);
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

    await settings.forgetList(list);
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

/// The list's icon: tapping it opens a picker. Needs the list's
/// [ListCubit] above it.
class _IconSection extends StatelessWidget {
  const _IconSection({required this.list});

  final ListRef list;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return BlocBuilder<ListCubit, ListState>(
      builder: (context, state) {
        final ready = state.list != null;
        return SettingsSection(
          children: [
            SettingsTile(
              leading: SymbolView(
                state.options.iconFor(list),
                size: 24,
                color: colors.onSurface,
              ),
              label: 'Icon',
              onTap: ready ? () => _pick(context, state.options.icon) : null,
            ),
          ],
        );
      },
    );
  }

  Future<void> _pick(BuildContext context, AppSymbol? current) async {
    final cubit = context.read<ListCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showAppSheet<_IconPick>(
      context,
      title: 'Icon',
      child: _IconPicker(
        current: current ?? ListOptions.defaultIcon(list),
        hasOwn: current != null,
      ),
    );
    if (picked == null) return;
    if (!await cubit.setIcon(picked.icon)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Couldn\'t save the icon')),
      );
    }
  }
}

/// What the icon picker closed with: an icon, or null for the default.
typedef _IconPick = ({AppSymbol? icon});

/// The symbol picker, closing as soon as one is picked, and a way back to
/// the default icon.
class _IconPicker extends StatelessWidget {
  const _IconPicker({required this.current, required this.hasOwn});

  final AppSymbol current;

  /// Whether the list has an icon of its own, to offer going back to the
  /// default.
  final bool hasOwn;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SymbolPicker(
          value: current,
          onChanged: (icon) =>
              Navigator.of(context).pop<_IconPick>((icon: icon)),
        ),
        if (hasOwn)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextButton(
              onPressed: () =>
                  Navigator.of(context).pop<_IconPick>((icon: null)),
              child: const Text('Use the default icon'),
            ),
          ),
      ],
    );
  }
}

/// The "Hide done items" switch. It's saved in the list's own file, so it
/// reads and writes that through the list's [ListCubit].
class _HideDoneSection extends StatelessWidget {
  const _HideDoneSection();

  @override
  Widget build(BuildContext context) => SettingsSection(
    children: [
      BlocBuilder<ListCubit, ListState>(
        builder: (context, state) {
          final hideDone = state.options.hideDone;
          // not until it's loaded, so it never shows the wrong way round
          final ready = state.list != null;
          void toggle() => _set(context, !hideDone);

          return SettingsTile(
            icon: Icons.visibility_off_outlined,
            label: 'Hide done items',
            trailing: Switch(
              value: hideDone,
              onChanged: ready ? (_) => toggle() : null,
            ),
            onTap: ready ? toggle : null,
          );
        },
      ),
    ],
  );

  Future<void> _set(BuildContext context, bool hide) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await context.read<ListCubit>().setHideDone(hide)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Couldn\'t save the setting')),
      );
    }
  }
}

/// The list's name, edited in place. Problems show as they're typed (empty,
/// hidden, path-like or taken); Done on the keyboard, or the check, renames
/// it. The Inbox keeps its name.
class _NameField extends StatefulWidget {
  const _NameField({super.key, required this.list, required this.onRename});

  final ListRef list;
  final Future<void> Function(String name) onRename;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final _name = TextEditingController(text: widget.list.name);

  /// The vault's lists, to flag a taken name while typing. Empty until
  /// loaded.
  List<ListRef> _existing = const [];

  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.list.isInbox) return;
    context.read<ListsRepository>().lists().then((lists) {
      if (mounted) setState(() => _existing = lists);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? get _problem => ListsRepository.nameProblem(
    _name.text,
    existing: _existing,
    renaming: widget.list,
  );

  bool get _changed => _name.text.trim() != widget.list.name;

  bool get _canSave => _changed && _problem == null && !_saving;

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onRename(_name.text);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inbox = widget.list.isInbox;

    return ListenableBuilder(
      listenable: _name,
      builder: (context, _) => TextField(
        controller: _name,
        // the Inbox is always there, as it's where things land by default
        enabled: !inbox && !_saving,
        style: theme.textTheme.titleLarge,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Name',
          border: const OutlineInputBorder(),
          helperText: inbox ? 'The Inbox can\'t be renamed' : null,
          errorText: _changed
              ? _problem ??
                    (_failed ? 'Couldn\'t rename the list. Try again.' : null)
              : null,
          suffixIcon: _changed
              ? IconButton(
                  tooltip: 'Rename',
                  icon: const Icon(Icons.check),
                  onPressed: _canSave ? _save : null,
                )
              : null,
        ),
        onSubmitted: (_) => _save(),
      ),
    );
  }
}
