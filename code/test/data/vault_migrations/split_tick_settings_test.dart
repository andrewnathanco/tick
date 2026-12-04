import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/vault_migrations/split_tick_settings.dart';

void main() {
  const settingsPath = SplitTickSettings.settingsPath;
  const listsPath = SplitTickSettings.listsPath;
  const step = SplitTickSettings();

  late InMemoryVaultRepository vault;

  void given(Map<String, String> files) =>
      vault = InMemoryVaultRepository(files);

  test('is needed only while settings.json holds list settings', () async {
    given({settingsPath: '{"defaultList": "Inbox.md"}'});
    expect(await step.needed(vault), isTrue);
    given({settingsPath: '{"version": 1}'});
    expect(await step.needed(vault), isFalse);
    given({});
    expect(await step.needed(vault), isFalse);
  });

  test('moves the list settings to lists.json', () async {
    given({
      settingsPath:
          '{"defaultList": "Lists/Groceries.md", '
          '"lists": {"Lists/Groceries.md": {"filter": {"done": "hide"}}}}',
    });
    await step.run(vault);

    expect(vault.files[settingsPath], '{}\n');
    expect(
      vault.files[listsPath],
      '{\n'
      '  "defaultList": "Lists/Groceries.md",\n'
      '  "lists": {\n'
      '    "Lists/Groceries.md": {\n'
      '      "filter": {\n'
      '        "done": "hide"\n'
      '      }\n'
      '    }\n'
      '  }\n'
      '}\n',
    );
  });

  test('keeps other keys in both files', () async {
    given({
      settingsPath: '{"defaultList": "Inbox.md", "theme": "dark"}',
      listsPath: '{"sort": "name"}',
    });
    await step.run(vault);

    expect(vault.files[settingsPath], contains('"theme": "dark"'));
    expect(vault.files[settingsPath], isNot(contains('defaultList')));
    expect(vault.files[listsPath], contains('"sort": "name"'));
    expect(vault.files[listsPath], contains('"defaultList": "Inbox.md"'));
  });

  test('running it again after it was cut off changes nothing', () async {
    // lists.json was written, settings.json not yet
    given({
      settingsPath: '{"defaultList": "Inbox.md"}',
      listsPath: '{"defaultList": "Inbox.md"}',
    });
    await step.run(vault);

    expect(vault.files[settingsPath], '{}\n');
    expect(vault.files[listsPath], '{\n  "defaultList": "Inbox.md"\n}\n');
  });
}
