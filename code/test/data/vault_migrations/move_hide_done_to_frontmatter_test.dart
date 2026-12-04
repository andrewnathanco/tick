import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/vault_migrations/move_hide_done_to_frontmatter.dart';

void main() {
  const step = MoveHideDoneToFrontmatter();
  const listsPath = '.tick/lists.json';
  const hidden = '---\ntick-hide-done: true\n---\n';

  late InMemoryVaultRepository vault;

  void given(Map<String, String> files) =>
      vault = InMemoryVaultRepository(files);

  test('is needed only while lists.json has filters', () async {
    given({
      listsPath: '{"lists": {"Tick/Lists/A.md": {"filter": {"done": "hide"}}}}',
    });
    expect(await step.needed(vault), isTrue);
    given({listsPath: '{"defaultList": "Tick/Lists/A.md"}'});
    expect(await step.needed(vault), isFalse);
    given({});
    expect(await step.needed(vault), isFalse);
  });

  test('moves hide done into each list\'s frontmatter', () async {
    given({
      'Tick/Lists/A.md': '---\ntags: [a]\n---\n- [x] milk\n',
      'Tick/Lists/B.md': '- [ ] eggs\n',
      listsPath:
          '{"defaultList": "Tick/Lists/A.md", "lists": {'
          '"Tick/Lists/A.md": {"filter": {"done": "hide"}}, '
          '"Tick/Lists/B.md": {"filter": {}}}}',
    });
    await step.run(vault);

    expect(
      vault.files['Tick/Lists/A.md'],
      '---\ntags: [a]\ntick-hide-done: true\n---\n- [x] milk\n',
    );
    expect(vault.files['Tick/Lists/B.md'], '- [ ] eggs\n'); // showed all
    expect(
      vault.files[listsPath],
      '{\n  "defaultList": "Tick/Lists/A.md"\n}\n',
    );
  });

  test('keeps a list\'s other settings', () async {
    given({
      'Tick/Lists/A.md': '',
      listsPath:
          '{"lists": {"Tick/Lists/A.md": '
          '{"sort": "name", "filter": {"done": "hide"}}}}',
    });
    await step.run(vault);

    expect(vault.files['Tick/Lists/A.md'], hidden);
    expect(vault.files[listsPath], contains('"sort": "name"'));
    expect(vault.files[listsPath], isNot(contains('filter')));
  });

  test('skips lists that are gone', () async {
    given({
      listsPath:
          '{"lists": {"Tick/Lists/Gone.md": {"filter": {"done": "hide"}}}}',
    });
    await step.run(vault);

    expect(vault.files.containsKey('Tick/Lists/Gone.md'), isFalse);
    expect(vault.files[listsPath], '{}\n');
  });

  test('running it again after it was cut off changes nothing', () async {
    // the list was updated, lists.json not yet
    given({
      'Tick/Lists/A.md': '$hidden- [ ] milk\n',
      listsPath: '{"lists": {"Tick/Lists/A.md": {"filter": {"done": "hide"}}}}',
    });
    await step.run(vault);

    expect(vault.files['Tick/Lists/A.md'], '$hidden- [ ] milk\n');
    expect(vault.files[listsPath], '{}\n');
  });
}
