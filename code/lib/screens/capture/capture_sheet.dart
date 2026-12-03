import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/screens/capture/captured_items.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';

/// Opens quick capture, adding to [list], the [ListCubit] of the list called
/// [listName].
///
/// The sheet stays open after each item, ready for the next; swipe it down
/// or tap outside it when done. Pasting several lines adds one item per
/// line.
Future<void> showCaptureSheet(
  BuildContext context, {
  required ListCubit list,
  required String listName,
}) => showAppSheet(
  context,
  title: 'Add to $listName',
  // the sheet opens above the home screen, so it's given the same cubit
  // the list shows: new items appear behind the sheet straight away
  child: BlocProvider.value(value: list, child: const CaptureForm()),
);

/// The quick capture field and Add button. Needs a [ListCubit] above it.
class CaptureForm extends StatefulWidget {
  const CaptureForm({super.key});

  @override
  State<CaptureForm> createState() => _CaptureFormState();
}

class _CaptureFormState extends State<CaptureForm> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  /// "Added: …" after a save, or why it failed.
  String? _status;
  bool _failed = false;
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final items = capturedItems(_text.text);
    if (items.isEmpty || _saving) return;

    setState(() => _saving = true);
    final saved = await context.read<ListCubit>().addAll(items);
    if (!mounted) return;

    setState(() {
      _saving = false;
      _failed = !saved;
      if (saved) {
        _text.clear();
        _status = items.length == 1
            ? 'Added: ${items.single}'
            : 'Added ${items.length} items';
      } else {
        // keep the text, so nothing typed is lost
        _status = 'Couldn\'t save. Your text is still here; try again.';
      }
    });
    if (saved) HapticFeedback.lightImpact();
    _focus.requestFocus(); // ready for the next thought
  }

  /// A hardware keyboard's Enter, or a paste ending in a line break, adds
  /// what's there.
  void _onChanged(String value) {
    if (value.endsWith('\n')) _submit();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TextField(
          controller: _text,
          focusNode: _focus,
          autofocus: true,
          // multi-line so pasted lists keep their line breaks; the return
          // key still adds, because of the send action
          minLines: 1,
          maxLines: 5,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.send,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'What\'s on your mind?',
            border: OutlineInputBorder(),
          ),
          onChanged: _onChanged,
          onSubmitted: (_) => _submit(),
        ),
        if (_status != null)
          Text(
            _status!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: _failed
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ListenableBuilder(
          listenable: _text,
          builder: (context, _) => AppButton(
            label: 'Add',
            icon: Icons.add,
            fullWidth: true,
            isLoading: _saving,
            onPressed: capturedItems(_text.text).isEmpty ? null : _submit,
          ),
        ),
      ],
    );
  }
}
