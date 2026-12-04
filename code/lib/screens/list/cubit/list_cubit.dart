import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';

/// Tells an item apart from the others well enough to follow it through
/// ticking off, which changes its done mark and updated time.
typedef ItemKey = ({String text, DateTime? added});

ItemKey keyOf(TaskItem item) => (text: item.text, added: item.added);

class ListState {
  const ListState({this.list, this.error, this.tickedHere = const {}});

  /// The list, or null until it has loaded.
  final TaskList? list;

  /// Why the last load or change failed, if it did.
  final Object? error;

  /// Items ticked off while this list was showing. A list that hides done
  /// items keeps these on screen until you leave it, so one doesn't vanish
  /// as you tick it.
  final Set<ItemKey> tickedHere;

  bool get loading => list == null && error == null;

  /// Whether [item] was ticked off while this list was showing.
  bool wasTickedHere(TaskItem item) =>
      item.done && tickedHere.contains(keyOf(item));
}

/// One list (such as the Inbox): loads it and applies changes.
class ListCubit extends Cubit<ListState> {
  ListCubit(this._lists, this.path) : super(const ListState());

  final ListsRepository _lists;

  /// The list's file, e.g. `Tick/Lists/Inbox.md`.
  final String path;

  /// Changes can finish after the list is closed (an Undo tapped after
  /// switching lists): they're still saved, just not shown.
  @override
  void emit(ListState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load() async {
    try {
      emit(_with(await _lists.read(path)));
    } catch (error) {
      emit(_failed(error));
    }
  }

  // Each change returns whether it was saved.

  Future<bool> add(String text) => _change(() => _lists.addItem(path, text));

  /// Adds several items in order, in one save.
  Future<bool> addAll(List<String> texts) =>
      _change(() => _lists.addItems(path, texts));

  Future<bool> setDone(int index, TaskItem item, bool done) => _change(
    () => _lists.setDone(path, index, item, done),
    ticked: (ticked) =>
        done ? {...ticked, keyOf(item)} : ({...ticked}..remove(keyOf(item))),
  );

  /// Removes [item], returning its line as written (for [restore]), or
  /// null if it couldn't be removed.
  Future<String?> remove(int index, TaskItem item) async {
    String? line;
    final removed = await _change(() async {
      final result = await _lists.removeItem(path, index, item);
      line = result.line;
      return result.list;
    });
    return removed ? line : null;
  }

  /// An item ticked off here stays on screen under its new text.
  Future<bool> edit(int index, TaskItem item, String text) {
    TaskList? edited;
    return _change(
      () async => edited = await _lists.editItem(path, index, item, text),
      ticked: (ticked) {
        if (!ticked.contains(keyOf(item))) return ticked;
        final updated = {...ticked}..remove(keyOf(item));
        final items = edited!.items;
        if (index < items.length && items[index].added == item.added) {
          updated.add(keyOf(items[index]));
        }
        return updated;
      },
    );
  }

  /// Puts back the [line] [remove] returned, where it was, to undo it.
  Future<bool> restore(int index, String line) =>
      _change(() => _lists.insertLine(path, index, line));

  /// Runs [change], then updates [ListState.tickedHere] with [ticked].
  /// (Removing an item leaves it there, for Undo to bring it back as it
  /// was.)
  Future<bool> _change(
    Future<TaskList> Function() change, {
    Set<ItemKey> Function(Set<ItemKey> ticked)? ticked,
  }) async {
    try {
      final list = await change();
      emit(
        ListState(
          list: list,
          tickedHere: ticked?.call(state.tickedHere) ?? state.tickedHere,
        ),
      );
      return true;
    } on ListItemChanged {
      await load(); // the file changed elsewhere: show what's there now
      return false;
    } catch (error) {
      emit(_failed(error));
      return false;
    }
  }

  ListState _with(TaskList list) =>
      ListState(list: list, tickedHere: state.tickedHere);

  ListState _failed(Object error) =>
      ListState(list: state.list, error: error, tickedHere: state.tickedHere);
}
