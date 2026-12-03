import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/data/lists_repository.dart';

/// Asks for a new name for [list] and renames it. Returns the renamed list,
/// or null if it was left as it was.
Future<ListRef?> showRenameListSheet(BuildContext context, ListRef list) =>
    showAppSheet<ListRef>(
      context,
      title: 'Rename list',
      child: _RenameListForm(list: list),
    );

class _RenameListForm extends StatefulWidget {
  const _RenameListForm({required this.list});

  final ListRef list;

  @override
  State<_RenameListForm> createState() => _RenameListFormState();
}

class _RenameListFormState extends State<_RenameListForm> {
  late final _name = TextEditingController(text: widget.list.name);

  /// The other lists, to flag a taken name while typing. Empty until loaded.
  List<ListRef> _existing = const [];

  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    context.read<ListsRepository>().lists().then((lists) {
      if (mounted) setState(() => _existing = lists);
    });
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

  Future<void> _save() async {
    if (_problem != null || _saving) return;
    if (!_changed) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      final renamed = await context.read<ListsRepository>().renameList(
        widget.list,
        _name.text,
      );
      if (mounted) Navigator.of(context).pop(renamed);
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
    return ListenableBuilder(
      listenable: _name,
      builder: (context, _) {
        final problem = _problem;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                // flagged as soon as it's typed, not after saving
                errorText:
                    problem ??
                    (_failed ? 'Couldn\'t rename the list. Try again.' : null),
              ),
              onSubmitted: (_) => _save(),
            ),
            AppButton(
              label: 'Rename',
              fullWidth: true,
              isLoading: _saving,
              onPressed: problem == null && _changed ? _save : null,
            ),
          ],
        );
      },
    );
  }
}
