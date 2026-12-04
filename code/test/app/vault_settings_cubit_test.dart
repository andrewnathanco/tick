import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';

void main() {
  const groceries = ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries');
  const shopping = ListRef(path: 'Tick/Lists/Shopping.md', name: 'Shopping');

  late InMemoryVaultRepository vault;

  VaultSettingsCubit build() {
    vault = InMemoryVaultRepository({'Tick/Lists/Groceries.md': ''});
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
  blocTest<VaultSettingsCubit, VaultSettings?>(
    'moves the default to a renamed list',
    build: build,
    act: (cubit) async {
      await cubit.load();
      await cubit.setDefaultList(groceries);
      expect(await cubit.moveList(groceries, shopping), isTrue);
    },
    verify: (cubit) => expect(cubit.state?.defaultList, shopping),
  );

  blocTest<VaultSettingsCubit, VaultSettings?>(
    'moving a list that isn\'t the default leaves the default',
    build: build,
    act: (cubit) async {
      await cubit.load();
      await cubit.moveList(groceries, shopping);
    },
    verify: (cubit) => expect(cubit.state?.defaultList, ListRef.inbox),
  );

  blocTest<VaultSettingsCubit, VaultSettings?>(
    'a deleted default hands back to the Inbox',
    build: build,
    act: (cubit) async {
      await cubit.load();
      await cubit.setDefaultList(groceries);
      expect(await cubit.forgetList(groceries), isTrue);
    },
    verify: (cubit) => expect(cubit.state, const VaultSettings()),
  );
}
