import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/commands/action_sheet.dart';
import 'package:tick/screens/commands/command_sheet.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/widgets/command_symbol_view.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// Lists the vault's commands, to edit or add to.
Future<void> showCommandsSheet(BuildContext context) =>
    showAppSheet(context, title: 'Commands', child: const CommandsList());

/// Needs a [CommandsCubit] above it.
class CommandsList extends StatefulWidget {
  const CommandsList({super.key});

  @override
  State<CommandsList> createState() => _CommandsListState();
}

class _CommandsListState extends State<CommandsList> {
  /// Paths of the vault's lists, to flag commands whose list is gone (only
  /// possible if it was deleted outside Tick). Null until loaded.
  Set<String>? _lists;

  @override
  void initState() {
    super.initState();
    context.read<ListsRepository>().lists().then((lists) {
      if (mounted) setState(() => _lists = {for (final l in lists) l.path});
    }, onError: (_) {});
  }

  bool _missing(Command command) {
    final path = command.action?.listPath;
    final lists = _lists;
    return path != null && lists != null && !lists.contains(path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<CommandsCubit, List<Command>>(
      builder: (context, commands) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (commands.isEmpty)
            Text(
              'No commands yet. Draw a chain on the pad and hold on its last '
              'dot to make one, or add one here.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            SettingsSection(
              children: [
                for (final command in commands)
                  SettingsTile(
                    leading: CommandSymbolView(command.symbol, size: 24),
                    label: command.name,
                    trailing: Text(
                      _missing(command)
                          ? 'List missing'
                          : describeAction(command.action),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _missing(command) || command.action == null
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    onTap: () => showCommandSheet(context, command: command),
                  ),
              ],
            ),
          SettingsSection(
            children: [
              SettingsTile(
                icon: Icons.add,
                label: 'New command',
                onTap: () => showCommandSheet(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
