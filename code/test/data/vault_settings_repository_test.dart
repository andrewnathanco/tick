import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';

void main() {
  const groceries = ListRef(path: 'Tick/Lists/Groceries.md', name: 'Groceries');

  late InMemoryVaultRepository vault;
  late VaultSettingsRepository settings;

  void given(Map<String, String> files) {
    vault = InMemoryVaultRepository(files);
    settings = VaultSettingsRepository(vault);
  }

  test('defaults to the Inbox without a settings file', () async {
    given({});
    expect(await settings.read(), const VaultSettings());
    expect((await settings.read()).defaultList, ListRef.inbox);
  });

  test('saves and reads back the default list', () async {
    given({'Tick/Lists/Groceries.md': ''});
    await settings.write(const VaultSettings(defaultList: groceries));

    expect(
      vault.files[VaultSettingsRepository.path],
      '{\n  "defaultList": "Tick/Lists/Groceries.md"\n}\n',
    );
    expect((await settings.read()).defaultList, groceries);
  });

  test('falls back to the Inbox when the default list is gone', () async {
    given({
      VaultSettingsRepository.path: '{"defaultList": "Tick/Lists/Old.md"}',
    });
    expect((await settings.read()).defaultList, ListRef.inbox);
  });

  test('ignores a broken settings file', () async {
    given({VaultSettingsRepository.path: '{not json'});
    expect(await settings.read(), const VaultSettings());
  });

  test('keeps other keys when saving', () async {
    given({
      'Tick/Lists/Groceries.md': '',
      VaultSettingsRepository.path: '{"theme": "dark"}',
    });
    await settings.write(const VaultSettings(defaultList: groceries));
    expect(vault.files[VaultSettingsRepository.path], contains('"theme"'));
  });

  test('keeps other keys, such as list settings from an older Tick', () async {
    given({
      'Tick/Lists/Groceries.md': '',
      VaultSettingsRepository.path: '{"lists": {"A.md": {"sort": "name"}}}',
    });
    await settings.write(const VaultSettings(defaultList: groceries));
    expect(vault.files[VaultSettingsRepository.path], contains('"sort"'));
  });
}
