import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/models/item_filter.dart';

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
  group('filters', () {
    const hideDone = ItemFilter(hideDone: true);

    test('saves each list\'s filter under its path', () async {
      given({});
      await settings.write(
        const VaultSettings().withFilter(groceries, hideDone),
      );

      expect(
        vault.files[VaultSettingsRepository.path],
        '{\n'
        '  "defaultList": "Tick/Lists/Inbox.md",\n'
        '  "lists": {\n'
        '    "Tick/Lists/Groceries.md": {\n'
        '      "filter": {\n'
        '        "done": "hide"\n'
        '      }\n'
        '    }\n'
        '  }\n'
        '}\n',
      );
      expect((await settings.read()).filterFor(groceries), hideDone);
    });

    test('a list without one shows everything', () async {
      given({});
      expect((await settings.read()).filterFor(groceries), ItemFilter.all);
    });

    test('showing everything again takes the entry out', () async {
      given({});
      final hiding = const VaultSettings().withFilter(groceries, hideDone);
      await settings.write(hiding);
      await settings.write(hiding.withFilter(groceries, ItemFilter.all));

      expect(
        vault.files[VaultSettingsRepository.path],
        isNot(contains('lists')),
      );
    });

    test('keeps a list\'s other keys', () async {
      given({
        VaultSettingsRepository.path:
            '{"lists": {"Tick/Lists/Groceries.md": {"sort": "name", '
            '"filter": {"done": "hide"}}}}',
      });
      await settings.write(const VaultSettings());

      expect(
        vault.files[VaultSettingsRepository.path],
        contains('"sort": "name"'),
      );
      expect((await settings.read()).filterFor(groceries), ItemFilter.all);
    });

    test('ignores entries it doesn\'t understand', () async {
      given({
        VaultSettingsRepository.path:
            '{"lists": {"A.md": 3, "B.md": {"filter": "x"}, '
            '"C.md": {"filter": {"done": "maybe"}}}}',
      });
      expect((await settings.read()).filters, isEmpty);
    });
  });
}
