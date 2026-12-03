import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/models/vault.dart';

/// The vaults to pick from. Null while loading.
class VaultsCubit extends Cubit<List<Vault>?> {
  VaultsCubit(this._repository) : super(null);

  final VaultsRepository _repository;

  Future<void> load() async => emit(await _repository.list());

  /// Creates a vault and reloads the list. Throws [ArgumentError] for a bad
  /// or taken name, leaving the list as it was.
  Future<Vault> create(String name) async {
    final vault = await _repository.create(name);
    await load();
    return vault;
  }
}
