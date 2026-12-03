import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/stores_repository.dart';
import 'package:tick/models/store.dart';

/// The stores to pick from. Null while loading.
class StoresCubit extends Cubit<List<Store>?> {
  StoresCubit(this._repository) : super(null);

  final StoresRepository _repository;

  Future<void> load() async => emit(await _repository.list());

  /// Creates a store and reloads the list. Throws [ArgumentError] for a bad
  /// or taken name, leaving the list as it was.
  Future<Store> create(String name) async {
    final store = await _repository.create(name);
    await load();
    return store;
  }
}
