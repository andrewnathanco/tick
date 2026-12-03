import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/commands/command_sheet.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/widgets/command_symbol_view.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// Lists the vault's commands, to edit or add to.
Future<void> showCommandsSheet(BuildContext context) =>
    showAppSheet(context, title: 'Commands', child: const CommandsList());

/// Needs a [CommandsCubit] above it.
class CommandsList extends StatelessWidget {
  const CommandsList({super.key});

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
