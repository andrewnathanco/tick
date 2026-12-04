import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/models/item_filter.dart';

void main() {
  const groceries = ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries');
  const shopping = ListRef(path: 'Tick/Lists/Shopping.md', name: 'Shopping');
  const hideDone = ItemFilter(hideDone: true);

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
    'sets and saves a list\'s filter',
    build: build,
    act: (cubit) async {
      await cubit.load();
      expect(await cubit.setFilter(groceries, hideDone), isTrue);
    },
    skip: 1,
    expect: () => [
      const VaultSettings(filters: {'Tick/Lists/Groceries.md': hideDone}),
    ],
    verify: (_) async => expect(
      (await VaultSettingsRepository(vault).read()).filterFor(groceries),
      hideDone,
    ),
  );

  blocTest<VaultSettingsCubit, VaultSettings?>(
    'moves the default and filter to a renamed list',
    build: build,
    act: (cubit) async {
      await cubit.load();
      await cubit.setDefaultList(groceries);
      await cubit.setFilter(groceries, hideDone);
      expect(await cubit.moveList(groceries, shopping), isTrue);
    },
    verify: (cubit) {
      expect(cubit.state?.defaultList, shopping);
      expect(cubit.state?.filters, {'Tick/Lists/Shopping.md': hideDone});
    },
  );

  blocTest<VaultSettingsCubit, VaultSettings?>(
    'moving a list that isn\'t the default leaves the default',
    build: build,
    act: (cubit) async {
      await cubit.load();
      await cubit.setFilter(groceries, hideDone);
      await cubit.moveList(groceries, shopping);
    },
    verify: (cubit) {
      expect(cubit.state?.defaultList, ListRef.inbox);
      expect(cubit.state?.filterFor(shopping), hideDone);
    },
  );

  blocTest<VaultSettingsCubit, VaultSettings?>(
    'forgets a deleted list, handing the default back to the Inbox',
    build: build,
    act: (cubit) async {
      await cubit.load();
      await cubit.setDefaultList(groceries);
      await cubit.setFilter(groceries, hideDone);
      expect(await cubit.forgetList(groceries), isTrue);
    },
    verify: (cubit) => expect(cubit.state, const VaultSettings()),
  );
}
