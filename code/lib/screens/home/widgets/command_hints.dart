import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/models/command.dart';

/// A line of the commands a chain could still become: the exact match first,
/// marked with a check, then up to two more.
class CommandHints extends StatelessWidget {
  const CommandHints({super.key, required this.commands, required this.chain});

  /// Commands whose chain starts with [chain], exact match first.
  final List<Command> commands;
  final List<int> chain;

  static const _maxShown = 3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium;

    if (commands.isEmpty) {
      return Text(
        'No matching command',
        style: style?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 4,
      children: [
        for (final command in commands.take(_maxShown))
          if (listEquals(command.chain, chain))
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Icon(Icons.check, size: 18, color: theme.colorScheme.tertiary),
                Text(
                  command.name,
                  style: style?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            )
          else
            Text(
              command.name,
              style: style?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
      ],
    );
  }
}
