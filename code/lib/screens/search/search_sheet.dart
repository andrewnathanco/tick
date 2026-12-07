import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/components/symbol_view.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/screens/search/cubit/search_cubit.dart';

/// Searches every list in the vault, by list name and item text. Returns
/// the list or item tapped, or null if closed.
Future<SearchPick?> showSearchSheet(BuildContext context) =>
    showAppSheet<SearchPick>(
      context,
      fullHeight: true, // room for results above the keyboard
      showClose: false,
      scrollable: false, // the results scroll themselves
      child: BlocProvider(
        create: (context) =>
            SearchCubit(context.read<ListsRepository>())..load(),
        child: const SearchView(),
      ),
    );

/// Needs a [SearchCubit] above it.
class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search items and lists',
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
            suffixIcon: ListenableBuilder(
              listenable: _query,
              builder: (context, _) => _query.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.close),
                      onPressed: _query.clear,
                    ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: BlocBuilder<SearchCubit, List<(ListRef, TaskList)>?>(
            builder: (context, loaded) => ListenableBuilder(
              listenable: _query,
              builder: (context, _) => _Results(
                query: _query.text.trim(),
                loading: loaded == null,
                results: context.read<SearchCubit>().search(_query.text),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.query,
    required this.loading,
    required this.results,
  });

  final String query;
  final bool loading;
  final SearchResults results;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (query.isEmpty) return const _Note('Find items and lists by name.');
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Align(
          alignment: Alignment.topCenter,
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (results.lists.isEmpty && results.items.isEmpty) {
      return _Note('Nothing matches "$query".');
    }

    // items grouped under their list, in the order they were found
    final groups = <ListRef, List<ItemHit>>{};
    for (final hit in results.items) {
      (groups[hit.list] ??= []).add(hit);
    }

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (results.lists.isNotEmpty) ...[
          const _Heading('Lists'),
          for (final list in results.lists)
            ListTile(
              leading: SymbolView(
                context.read<SearchCubit>().iconFor(list),
                size: 24,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              title: _Highlighted(list.name, query),
              onTap: () =>
                  Navigator.of(context)
                      .pop<SearchPick>((list: list, hit: null)),
            ),
        ],
        for (final MapEntry(key: list, value: hits) in groups.entries) ...[
          _Heading(list.name),
          for (final hit in hits)
            ListTile(
              leading: Icon(
                hit.item.done
                    ? Icons.check_box_outlined
                    : Icons.check_box_outline_blank,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              title: _Highlighted(hit.item.text, query, done: hit.item.done),
              onTap: () =>
                  Navigator.of(context).pop<SearchPick>((list: list, hit: hit)),
            ),
        ],
      ],
    );
  }
}

/// [text] with each match of [query] in bold.
class _Highlighted extends StatelessWidget {
  const _Highlighted(this.text, this.query, {this.done = false});

  final String text;
  final String query;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final base = done
        ? TextStyle(
            decoration: TextDecoration.lineThrough,
            color: colors.onSurfaceVariant,
          )
        : null;
    final match = TextStyle(
      fontWeight: FontWeight.bold,
      color: done ? null : colors.primary,
    );

    final spans = <TextSpan>[];
    final lower = text.toLowerCase();
    final needle = query.toLowerCase();
    var start = 0;
    while (needle.isNotEmpty) {
      final at = lower.indexOf(needle, start);
      if (at == -1) break;
      if (at > start) spans.add(TextSpan(text: text.substring(start, at)));
      spans.add(
        TextSpan(text: text.substring(at, at + needle.length), style: match),
      );
      start = at + needle.length;
    }
    spans.add(TextSpan(text: text.substring(start)));

    return Text.rich(TextSpan(style: base, children: spans));
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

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
