import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/symbol_view.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/models/list_options.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';
import 'package:tick/screens/list/item_sheet.dart';

/// Shows the list from the nearest [ListCubit]: a title, then its items with
/// checkboxes. Checking one off saves it straight away; tapping its text
/// opens the item sheet.
///
/// A list that hides done items (see [ListState.options]) still shows the
/// ones ticked off here, until the list is left (see
/// [ListState.tickedHere]).
class TaskListView extends StatelessWidget {
  const TaskListView({
    super.key,
    required this.title,
    this.defaultIcon,
    this.padding = EdgeInsets.zero,
    this.onTitleTap,
  });

  final String title;

  /// Shown before the title when the list has no icon of its own (see
  /// [ListOptions.icon]). With neither, the title has no icon.
  final AppSymbol? defaultIcon;

  /// Makes the title a button with a chevron, e.g. to switch lists.
  final VoidCallback? onTitleTap;

  /// Around the scrolling list, e.g. to keep the last items clear of the
  /// command pad's bottom row.
  final EdgeInsets padding;

  Future<void> _openItem(BuildContext context, TaskItem item) =>
      openItemDetails(
        context,
        list: context.read<ListCubit>(),
        listName: title,
        item: item,
        messageBottom: padding.bottom,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<ListCubit, ListState>(
      builder: (context, state) {
        final list = state.list;
        final items = list?.items ?? const [];
        final options = state.options;
        final showing = [
          for (final item in items)
            if (options.shows(item) || state.wasTickedHere(item)) item,
        ];

        return ListView(
          padding: padding,
          children: [
            _Title(title, icon: options.icon ?? defaultIcon, onTap: onTitleTap),
            if (state.loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.error != null && list == null)
              _Message('Couldn\'t load $title')
            else if (items.isEmpty)
              const _Message('Nothing here yet')
            else if (showing.isEmpty)
              const _Message('All done')
            else
              for (final item in showing)
                ListTile(
                  key: ValueKey(item.id),
                  leading: Checkbox(
                    value: item.done,
                    onChanged: (done) =>
                        context.read<ListCubit>().setDone(item, done ?? false),
                  ),
                  title: Text(
                    item.text,
                    style: item.done
                        ? TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: theme.colorScheme.onSurfaceVariant,
                          )
                        : null,
                  ),
                  onTap: () => _openItem(context, item),
                ),
          ],
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text, {this.icon, this.onTap});

  final String text;
  final AppSymbol? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.headlineMedium;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                if (icon case final icon?)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: SymbolView(
                      icon,
                      size: (style?.fontSize ?? 28) * 0.9,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                Flexible(
                  child: Text(
                    text,
                    style: style,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onTap != null)
                  Icon(
                    Icons.keyboard_arrow_down,
                    size: style?.fontSize,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        text,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
