import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';

void main() {
  const groceries = ListRef(path: 'Lists/Groceries.md', name: 'Groceries');

  late InMemoryVaultRepository vault;

  VaultSettingsCubit build() {
    vault = InMemoryVaultRepository({'Lists/Groceries.md': ''});
    return VaultSettingsCubit(VaultSettingsRepository(vault));
  }

  blocTest<VaultSettingsCubit, VaultSettings?>(
    'loads the defaults for a new vault',
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [const VaultSettings()],
  );

  blocTest<VaultSettingsCubit, VaultSettings?>(
    'sets and saves the default list',
    build: build,
    act: (cubit) async {
      await cubit.load();
      expect(await cubit.setDefaultList(groceries), isTrue);
    },
    expect: () => [
      const VaultSettings(),
      const VaultSettings(defaultList: groceries),
    ],
    verify: (_) async => expect(
      (await VaultSettingsRepository(vault).read()).defaultList,
      groceries,
    ),
  );
}
