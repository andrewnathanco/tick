import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/data/lists_repository.dart';

/// A list name field that flags problems as they're typed (empty, hidden,
/// path-like or taken), and a button that saves it. Closes its sheet with
/// the saved list, or with nothing if a rename left the name as it was.
class ListNameForm extends StatefulWidget {
  const ListNameForm({
    super.key,
    required this.buttonLabel,
    required this.save,
    this.renaming,
  });

  final String buttonLabel;

  /// Creates or renames the list. Throws if that fails.
  final Future<ListRef> Function(ListsRepository lists, String name) save;

  /// The list being renamed, which may keep its own name. Null for a new
  /// list.
  final ListRef? renaming;

  @override
  State<ListNameForm> createState() => _ListNameFormState();
}

class _ListNameFormState extends State<ListNameForm> {
  late final _name = TextEditingController(text: widget.renaming?.name);

  /// The vault's lists, to flag a taken name while typing. Empty until
  /// loaded.
  List<ListRef> _existing = const [];

  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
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
    renaming: widget.renaming,
  );

  bool get _changed => _name.text.trim() != widget.renaming?.name;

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
      final list = await widget.save(
        context.read<ListsRepository>(),
        _name.text,
      );
      if (mounted) Navigator.of(context).pop(list);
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
        // nothing typed yet isn't worth flagging
        final problem = _name.text.isEmpty ? null : _problem;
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
                hintText: 'List name',
                border: const OutlineInputBorder(),
                errorText:
                    problem ??
                    (_failed ? 'Couldn\'t save the list. Try again.' : null),
              ),
              onSubmitted: (_) => _save(),
            ),
            AppButton(
              label: widget.buttonLabel,
              fullWidth: true,
              isLoading: _saving,
              onPressed: _problem == null && _changed ? _save : null,
            ),
          ],
        );
      },
    );
  }
}
