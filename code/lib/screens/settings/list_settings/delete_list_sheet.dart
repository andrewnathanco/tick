import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/widgets/command_symbol_view.dart';

/// Asks whether to delete [list] and everything in it, along with
/// [commands], the commands that use it. Returns true if the user confirmed.
Future<bool> showDeleteListSheet(
  BuildContext context,
  ListRef list, {
  List<Command> commands = const [],
}) async {
  final confirmed = await showAppSheet<bool>(
    context,
    title: 'Delete "${list.name}"?',
    child: _DeleteListForm(list: list, commands: commands),
  );
  return confirmed ?? false;
}

class _DeleteListForm extends StatefulWidget {
  const _DeleteListForm({required this.list, required this.commands});

  final ListRef list;
  final List<Command> commands;

  @override
  State<_DeleteListForm> createState() => _DeleteListFormState();
}

class _DeleteListFormState extends State<_DeleteListForm> {
  /// How many items will go with it, once counted.
  int? _count;

  @override
  void initState() {
    super.initState();
    context.read<ListsRepository>().read(widget.list.path).then((list) {
      if (mounted) setState(() => _count = list.items.length);
    }, onError: (_) {});
  }

  String get _message {
    final what = switch (_count) {
      null => 'the list and everything in it',
      0 => 'the list',
      1 => 'the list and its 1 item',
      final count => 'the list and its $count items',
    };
    return 'This deletes $what. It can\'t be undone.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(
          _message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (widget.commands.isNotEmpty) ...[
          Text(
            widget.commands.length == 1
                ? '1 command uses this list and will be deleted too:'
                : '${widget.commands.length} commands use this list and will '
                      'be deleted too:',
            style: theme.textTheme.bodyMedium,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final command in widget.commands)
                Chip(
                  avatar: CommandSymbolView(command.symbol, size: 18),
                  label: Text(command.name),
                ),
            ],
          ),
        ],
        AppButton(
          label: switch (widget.commands.length) {
            0 => 'Delete list',
            1 => 'Delete list and 1 command',
            final count => 'Delete list and $count commands',
          },
          icon: Icons.delete_outline,
          variant: AppButtonVariant.destructive,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
