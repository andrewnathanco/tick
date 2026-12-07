import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/components/symbol_view.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/list_picker/cubit/lists_cubit.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// Opens the list picker, with [current] ticked. Each list shows its icon. Returns the list picked or
/// created, or null if the sheet was dismissed.
Future<ListRef?> showListPicker(
  BuildContext context, {
  required ListRef current,
}) => showAppSheet<ListRef>(
  context,
  title: 'Lists',
  child: BlocProvider(
    create: (context) => ListsCubit(context.read<ListsRepository>())..load(),
    child: ListPicker(current: current),
  ),
);

/// A search field over the vault's lists. Typing a name that isn't taken
/// offers to create it. Needs a [ListsCubit] above it.
class ListPicker extends StatefulWidget {
  const ListPicker({super.key, required this.current});

  final ListRef current;

  @override
  State<ListPicker> createState() => _ListPickerState();
}

class _ListPickerState extends State<ListPicker> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  bool _creating = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _name => _query.text.trim();

  List<ListRef> _matches(List<ListRef> lists) {
    final query = _name.toLowerCase();
    return [
      for (final list in lists)
        if (list.name.toLowerCase().contains(query)) list,
    ];
  }

  /// The list named exactly what's typed, ignoring case.
  ListRef? _exact(List<ListRef> lists) {
    final query = _name.toLowerCase();
    for (final list in lists) {
      if (list.name.toLowerCase() == query) return list;
    }
    return null;
  }

  /// The keyboard's done key: open the list with that name, or create it.
  void _submit() {
    final lists = context.read<ListsCubit>().state?.lists;
    if (lists == null || _name.isEmpty) return;
    final exact = _exact(lists);
    exact != null ? Navigator.of(context).pop(exact) : _create();
  }

  Future<void> _create() async {
    if (_name.isEmpty || _creating) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final list = await context.read<ListsCubit>().create(_name);
      if (mounted) Navigator.of(context).pop(list);
    } on ArgumentError {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error = 'List names can\'t start with "." or contain / or \\.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error = 'Couldn\'t create the list. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _query,
          focusNode: _focus,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Search or name a new list',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
            ),
          ),
        BlocBuilder<ListsCubit, ListChoices?>(
          builder: (context, choices) {
            if (choices == null) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final lists = choices.lists;
            return ListenableBuilder(
              listenable: _query,
              builder: (context, _) {
                final matches = _matches(lists);
                final canCreate = _name.isNotEmpty && _exact(lists) == null;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (matches.isNotEmpty)
                      SettingsSection(
                        children: [
                          for (final list in matches)
                            SettingsTile(
                              leading: SymbolView(
                                choices.iconFor(list),
                                size: 24,
                                color: colors.onSurface,
                              ),
                              label: list.name,
                              trailing: list == widget.current
                                  ? Icon(Icons.check, color: colors.primary)
                                  : const SizedBox.shrink(),
                              onTap: () => Navigator.of(context).pop(list),
                            ),
                        ],
                      ),
                    if (canCreate)
                      SettingsSection(
                        children: [
                          SettingsTile(
                            icon: Icons.add,
                            label: 'Create "$_name"',
                            trailing: _creating
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                            onTap: _create,
                          ),
                        ],
                      )
                    else if (_name.isEmpty)
                      // nothing typed yet: point at the field
                      SettingsSection(
                        children: [
                          SettingsTile(
                            icon: Icons.add,
                            label: 'New list',
                            trailing: const SizedBox.shrink(),
                            onTap: _focus.requestFocus,
                          ),
                        ],
                      ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}
