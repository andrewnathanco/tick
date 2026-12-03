import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/task_list_format.dart';

class ListState {
  const ListState({this.list, this.error});

  /// The list, or null until it has loaded.
  final TaskList? list;

  /// Why the last load or change failed, if it did.
  final Object? error;

  bool get loading => list == null && error == null;
}

/// One list (such as the Inbox): loads it and applies changes.
class ListCubit extends Cubit<ListState> {
  ListCubit(this._lists, this.path) : super(const ListState());

  final ListsRepository _lists;

  /// The list's file, e.g. `Inbox.md`.
  final String path;

  /// Changes can finish after the list is closed (an Undo tapped after
  /// switching lists): they're still saved, just not shown.
  @override
  void emit(ListState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load() async {
    try {
      emit(ListState(list: await _lists.read(path)));
    } catch (error) {
      emit(ListState(list: state.list, error: error));
    }
  }

  // Each change returns whether it was saved.

  Future<bool> add(String text) => _change(() => _lists.addItem(path, text));

  /// Adds several items in order, in one save.
  Future<bool> addAll(List<String> texts) =>
      _change(() => _lists.addItems(path, texts));

  Future<bool> setDone(int index, TaskItem item, bool done) =>
      _change(() => _lists.setDone(path, index, item, done));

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

  Future<bool> edit(int index, TaskItem item, String text) =>
      _change(() => _lists.editItem(path, index, item, text));

  /// Puts back the [line] [remove] returned, where it was, to undo it.
  Future<bool> restore(int index, String line) =>
      _change(() => _lists.insertLine(path, index, line));

  Future<bool> _change(Future<TaskList> Function() change) async {
    try {
      emit(ListState(list: await change()));
      return true;
    } on ListItemChanged {
      await load(); // the file changed elsewhere: show what's there now
      return false;
    } catch (error) {
      emit(ListState(list: state.list, error: error));
      return false;
    }
  }
}
