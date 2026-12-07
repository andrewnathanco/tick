import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/components/symbol_picker.dart';
import 'package:tick/components/symbol_view.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/commands/action_sheet.dart';
import 'package:tick/screens/commands/record_chain_screen.dart';
import 'package:tick/screens/commands/widgets/chain_preview.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// Creates a command, or edits [command] (with the option to delete it).
///
/// A new command starts with [chain], e.g. the one just drawn on the pad.
/// Returns the command as saved, or null if nothing was saved.
Future<Command?> showCommandSheet(
  BuildContext context, {
  Command? command,
  List<int> chain = const [],
}) => showAppSheet<Command>(
  context,
  title: command == null ? 'New command' : 'Edit command',
  child: CommandForm(command: command, chain: chain),
);

/// The command's name, symbol and chain. Needs a [CommandsCubit] above it.
class CommandForm extends StatefulWidget {
  const CommandForm({super.key, this.command, this.chain = const []});

  final Command? command;
  final List<int> chain;

  @override
  State<CommandForm> createState() => _CommandFormState();
}

class _CommandFormState extends State<CommandForm> {
  late final _name = TextEditingController(text: widget.command?.name);
  late AppSymbol _symbol = widget.command?.symbol ?? const IconSymbol('bolt');
  late List<int> _chain = widget.command?.chain ?? widget.chain;
  late CommandAction? _action = widget.command?.action;

  /// Whether a symbol was picked here. Until one is, a new command takes
  /// the icon of the list its action uses.
  bool _symbolPicked = false;
  bool _saving = false;
  bool _failed = false;

  bool get _isNew => widget.command == null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final commands = context.read<CommandsCubit>();
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      final Command saved;
      if (widget.command case final command?) {
        saved = command.copyWith(
          name: _name.text.trim(),
          chain: _chain,
          symbol: _symbol,
          action: _action,
        );
        await commands.update(saved);
      } else {
        saved = await commands.create(
          name: _name.text,
          chain: _chain,
          symbol: _symbol,
          action: _action,
        );
      }
      if (mounted) Navigator.of(context).pop(saved);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _pickAction() async {
    final lists = context.read<ListsRepository>();
    final action = await showActionSheet(context, current: _action);
    if (!mounted || action == null) return;
    setState(() => _action = action);

    final path = action.listPath;
    if (!_isNew || _symbolPicked || path == null) return;
    final AppSymbol icon;
    try {
      icon = (await lists.optionsOf(path)).iconFor(ListRef.fromPath(path));
    } catch (_) {
      return; // can't read the list: keep the symbol
    }
    // not if a symbol was picked, or another action chosen, meanwhile
    if (mounted && !_symbolPicked && _action == action) {
      setState(() => _symbol = icon);
    }
  }

  Future<void> _record() async {
    final chain = await recordChain(context);
    if (mounted && chain != null) setState(() => _chain = chain);
  }

  Future<void> _delete() async {
    final command = widget.command!;
    final commands = context.read<CommandsCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final int index;
    try {
      index = await commands.delete(command);
    } catch (_) {
      setState(() => _failed = true);
      return;
    }
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${command.name}"'),
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => commands.restore(command, index),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final commands = context.watch<CommandsCubit>();
    final chainProblem = commands.chainProblem(_chain, editing: widget.command);

    return ListenableBuilder(
      listenable: _name,
      builder: (context, _) {
        final nameProblem = CommandsCubit.nameProblem(_name.text);
        final canSave =
            nameProblem == null &&
            chainProblem == null &&
            CommandsCubit.actionProblem(_action) == null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Row(
              spacing: 12,
              children: [
                SymbolView(_symbol, size: 40),
                Expanded(
                  child: TextField(
                    controller: _name,
                    autofocus: _isNew,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            _Label('Symbol', theme),
            SymbolPicker(
              value: _symbol,
              onChanged: (symbol) => setState(() {
                _symbol = symbol;
                _symbolPicked = true;
              }),
            ),
            _Label('Action', theme),
            SettingsSection(
              children: [
                SettingsTile(
                  icon: _action?.icon ?? Icons.touch_app_outlined,
                  label: _action?.description ?? 'Choose an action',
                  onTap: _pickAction,
                ),
              ],
            ),
            _Label('Chain', theme),
            if (_chain.isEmpty)
              Text(
                'No chain yet. Record one on the pad.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else ...[
              if (chainProblem != null)
                Text(
                  chainProblem,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ChainPreview(chain: _chain),
            ],
            AppButton(
              label: 'Record command',
              icon: Icons.fiber_manual_record,
              variant: AppButtonVariant.secondary,
              fullWidth: true,
              onPressed: _record,
            ),
            if (_failed)
              Text(
                'Couldn\'t save. Try again.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            AppButton(
              label: _isNew ? 'Create command' : 'Save',
              fullWidth: true,
              isLoading: _saving,
              onPressed: canSave ? _save : null,
            ),
            if (!_isNew)
              AppButton(
                label: 'Delete command',
                icon: Icons.delete_outline,
                variant: AppButtonVariant.text,
                fullWidth: true,
                onPressed: _delete,
              ),
          ],
        );
      },
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, this.theme);

  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: theme.textTheme.titleSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    ),
  );
}
