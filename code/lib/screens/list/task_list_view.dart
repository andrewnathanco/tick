import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';

/// Shows the list from the nearest [ListCubit]: a title, then its items with
/// checkboxes. Checking one off saves it straight away.
class TaskListView extends StatelessWidget {
  const TaskListView({
    super.key,
    required this.title,
    this.padding = EdgeInsets.zero,
  });

  final String title;

  /// Around the scrolling list, e.g. to keep the last items clear of the
  /// command pad's bottom row.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<ListCubit, ListState>(
      builder: (context, state) {
        final list = state.list;
        final items = list?.items ?? const [];

        return ListView(
          padding: padding,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(title, style: theme.textTheme.headlineMedium),
            ),
            if (state.loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.error != null && list == null)
              _Message('Couldn\'t load $title')
            else if (items.isEmpty)
              const _Message('Nothing here yet')
            else
              for (final (index, item) in items.indexed)
                CheckboxListTile(
                  value: item.done,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    item.text,
                    style: item.done
                        ? TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: theme.colorScheme.onSurfaceVariant,
                          )
                        : null,
                  ),
                  onChanged: (done) => context.read<ListCubit>().setDone(
                    index,
                    item,
                    done ?? false,
                  ),
                ),
          ],
        );
      },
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
