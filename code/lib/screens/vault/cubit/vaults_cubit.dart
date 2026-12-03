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

  bool get canLink => _repository.canLink;

  /// Asks for a folder elsewhere to add as a vault. Null if cancelled.
  Future<Vault?> link() async {
    final vault = await _repository.link();
    if (vault != null) await load();
    return vault;
  }

  Future<bool> isAvailable(Vault vault) => _repository.isAvailable(vault);

  /// Takes a linked vault off the list; its files stay where they are.
  Future<void> unlink(Vault vault) async {
    await _repository.delete(vault);
    await load();
  }
}
