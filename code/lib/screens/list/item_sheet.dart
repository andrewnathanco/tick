import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// What the item sheet was closed with, for the caller to carry out (and
/// show a message for).
enum ItemAction { copy, delete }

/// Opens the details of [item], which is at [index] in [list]: its text to
/// edit, where it lives, and actions (mark done, copy, delete).
///
/// Edits and the done toggle are saved from the sheet. Copy and delete close
/// the sheet with an [ItemAction] for the caller, so it can confirm them
/// (and undo a delete) in its own snackbar.
Future<ItemAction?> showItemSheet(
  BuildContext context, {
  required ListCubit list,
  required String listName,
  required int index,
  required TaskItem item,
}) => showAppSheet<ItemAction>(
  context,
  title: 'Item',
  child: BlocProvider.value(
    value: list,
    child: ItemDetails(listName: listName, index: index, item: item),
  ),
);

/// Opens [item]'s details and carries out what the sheet closes with:
/// copying its text, or deleting it with an Undo. Messages float
/// [messageBottom] above the bottom of the screen, e.g. to clear the pad.
Future<void> openItemDetails(
  BuildContext context, {
  required ListCubit list,
  required String listName,
  required int index,
  required TaskItem item,
  double messageBottom = 0,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  void showMessage(String text, {SnackBarAction? action}) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis),
        action: action,
        // with an action, snackbars stay until dismissed unless told not to
        persist: false,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(16, 0, 16, messageBottom),
      ),
    );

  final action = await showItemSheet(
    context,
    list: list,
    listName: listName,
    index: index,
    item: item,
  );
  switch (action) {
    case ItemAction.copy:
      await Clipboard.setData(ClipboardData(text: item.text));
      showMessage('Copied');
    case ItemAction.delete:
      final line = await list.remove(index, item);
      if (line == null) {
        showMessage('Couldn\'t delete "${item.text}"');
        return;
      }
      HapticFeedback.lightImpact();
      showMessage(
        'Deleted "${item.text}"',
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => list.restore(index, line),
        ),
      );
    case null:
      break;
  }
}

/// The body of the item sheet. Needs a [ListCubit] above it.
class ItemDetails extends StatefulWidget {
  const ItemDetails({
    super.key,
    required this.listName,
    required this.index,
    required this.item,
  });

  final String listName;
  final int index;
  final TaskItem item;

  @override
  State<ItemDetails> createState() => _ItemDetailsState();
}

class _ItemDetailsState extends State<ItemDetails> {
  /// "Added 3 Dec, 14:32 · Updated today, 09:10", or null if neither is
  /// known (an item from before these were kept, or from another app).
  String? _history(TaskItem item) {
    final parts = [
      if (item.added case final added?) 'Added ${formatWhen(added)}',
      if (item.updated case final updated?) 'Updated ${formatWhen(updated)}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  late final _text = TextEditingController(text: widget.item.text);
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _changed {
    final text = _text.text.trim();
    return text.isNotEmpty && text != widget.item.text;
  }

  Future<void> _save() async {
    if (!_changed || _saving) return;
    setState(() => _saving = true);
    final saved = await context.read<ListCubit>().edit(
      widget.index,
      widget.item,
      _text.text,
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  Future<void> _toggleDone() async {
    final navigator = Navigator.of(context);
    await context.read<ListCubit>().setDone(
      widget.index,
      widget.item,
      !widget.item.done,
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _text,
          minLines: 1,
          maxLines: 5,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 8),
        Text(
          _failed
              ? 'Couldn\'t save. Your text is still here; try again.'
              : 'In ${widget.listName} · ${item.done ? 'Done' : 'Open'}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: _failed
                ? theme.colorScheme.error
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (_history(item) case final history?)
          Text(
            history,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        // Save only shows once the text has changed
        ListenableBuilder(
          listenable: _text,
          builder: (context, _) => _changed
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: AppButton(
                    label: 'Save',
                    icon: Icons.check,
                    fullWidth: true,
                    isLoading: _saving,
                    onPressed: _save,
                  ),
                )
              : const SizedBox.shrink(),
        ),
        SettingsSection(
          children: [
            SettingsTile(
              icon: item.done ? Icons.undo : Icons.check_circle_outline,
              label: item.done ? 'Mark as not done' : 'Mark as done',
              trailing: const SizedBox.shrink(),
              onTap: _toggleDone,
            ),
            SettingsTile(
              icon: Icons.copy,
              label: 'Copy text',
              trailing: const SizedBox.shrink(),
              onTap: () => Navigator.of(context).pop(ItemAction.copy),
            ),
            SettingsTile(
              icon: Icons.delete_outline,
              label: 'Delete',
              destructive: true,
              trailing: const SizedBox.shrink(),
              onTap: () => Navigator.of(context).pop(ItemAction.delete),
            ),
          ],
        ),
      ],
    );
  }
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// A time as people say it: "today, 14:32", "yesterday, 09:10",
/// "3 Dec, 14:32", or "3 Dec 2025, 14:32" for another year. [now] is for
/// tests.
String formatWhen(DateTime time, {DateTime? now}) {
  final t = time.toLocal();
  final today = now ?? DateTime.now();
  final clock =
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  final day = DateTime(t.year, t.month, t.day);
  final daysAgo = DateTime(
    today.year,
    today.month,
    today.day,
  ).difference(day).inDays;
  if (daysAgo == 0) return 'today, $clock';
  if (daysAgo == 1) return 'yesterday, $clock';
  final date = t.year == today.year
      ? '${t.day} ${_months[t.month - 1]}'
      : '${t.day} ${_months[t.month - 1]} ${t.year}';
  return '$date, $clock';
}
