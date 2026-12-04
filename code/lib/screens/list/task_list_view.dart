import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/models/item_filter.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';
import 'package:tick/screens/list/item_sheet.dart';

/// Shows the list from the nearest [ListCubit]: a title, then its items with
/// checkboxes. Checking one off saves it straight away; tapping its text
/// opens the item sheet.
///
/// Only items [filter] matches show, except that items ticked off here stay
/// until the list is left (see [ListState.tickedHere]).
class TaskListView extends StatelessWidget {
  const TaskListView({
    super.key,
    required this.title,
    this.padding = EdgeInsets.zero,
    this.onTitleTap,
    this.filter = ItemFilter.all,
  });

  final String title;

  /// Which items show.
  final ItemFilter filter;

  /// Makes the title a button with a chevron, e.g. to switch lists.
  final VoidCallback? onTitleTap;

  /// Around the scrolling list, e.g. to keep the last items clear of the
  /// command pad's bottom row.
  final EdgeInsets padding;

  Future<void> _openItem(BuildContext context, int index, TaskItem item) =>
      openItemDetails(
        context,
        list: context.read<ListCubit>(),
        listName: title,
        index: index,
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
        // numbered as in the whole list, which is how changes find them
        final showing = [
          for (final (index, item) in items.indexed)
            if (filter.matches(item) || state.wasTickedHere(item))
              (index, item),
        ];

        return ListView(
          padding: padding,
          children: [
            _Title(title, onTap: onTitleTap),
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
              for (final (index, item) in showing)
                ListTile(
                  leading: Checkbox(
                    value: item.done,
                    onChanged: (done) => context.read<ListCubit>().setDone(
                      index,
                      item,
                      done ?? false,
                    ),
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
                  onTap: () => _openItem(context, index, item),
                ),
          ],
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text, {this.onTap});

  final String text;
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
