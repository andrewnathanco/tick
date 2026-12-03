import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/lists_repository.dart';

/// The vault's lists to pick from: the Inbox, then the rest by name. Null
/// while loading.
class ListsCubit extends Cubit<List<ListRef>?> {
  ListsCubit(this._lists) : super(null);

  final ListsRepository _lists;

  Future<void> load() async => emit(await _lists.lists());

  /// Creates a list and reloads. Throws [ArgumentError] for a bad or taken
  /// name, leaving the lists as they were.
  Future<ListRef> create(String name) async {
    final list = await _lists.createList(name);
    await load();
    return list;
  }
}
