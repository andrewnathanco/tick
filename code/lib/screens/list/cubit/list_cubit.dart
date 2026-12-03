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

  Future<void> load() async {
    try {
      emit(ListState(list: await _lists.read(path)));
    } catch (error) {
      emit(ListState(list: state.list, error: error));
    }
  }

  Future<void> add(String text) => _change(() => _lists.addItem(path, text));

  Future<void> setDone(int index, TaskItem item, bool done) =>
      _change(() => _lists.setDone(path, index, item, done));

  Future<void> remove(int index, TaskItem item) =>
      _change(() => _lists.removeItem(path, index, item));

  Future<void> _change(Future<TaskList> Function() change) async {
    try {
      emit(ListState(list: await change()));
    } on ListItemChanged {
      await load(); // the file changed elsewhere: show what's there now
    } catch (error) {
      emit(ListState(list: state.list, error: error));
    }
  }
}
