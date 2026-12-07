import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/vault_migrations/give_items_ids.dart';

void main() {
  late InMemoryVaultRepository vault;
  late GiveItemsIds step;

  void given(Map<String, String> files) {
    vault = InMemoryVaultRepository(files);
    var count = 0;
    step = GiveItemsIds(newId: () => 'id${++count}');
  }

  test('is needed while some item has no ID', () async {
    given({
      'Tick/Lists/A.md': '- [ ] milk ^m\n',
      'Tick/Lists/B.md': '- [ ] x\n',
    });
    expect(await step.needed(vault), isTrue);
    given({'Tick/Lists/A.md': '- [ ] milk ^m\n', 'Tick/Lists/B.md': '# B\n'});
    expect(await step.needed(vault), isFalse);
    given({});
    expect(await step.needed(vault), isFalse);
  });

  test('is needed while two items in a list share an ID', () async {
    given({'Tick/Lists/A.md': '- [ ] milk ^m\n- [ ] eggs ^m\n'});
    expect(await step.needed(vault), isTrue);
  });

  test('adds an ID to the end of each item, changing nothing else', () async {
    given({
      'Tick/Lists/Inbox.md':
          '---\ntags: [a]\n---\n# Shop\n'
          '- [ ] milk [added:: 2026-11-01T08:00]\n'
          '  * [x] eggs ^e\n'
          'a note\n'
          '- [ ] eggs again ^e\n',
      'Tick/Lists/Work.md': '- [ ] call\n',
      'Notes.md': '- [ ] not a list\n',
    });

    await step.run(vault);

    expect(
      vault.files['Tick/Lists/Inbox.md'],
      '---\ntags: [a]\n---\n# Shop\n'
      '- [ ] milk [added:: 2026-11-01T08:00] ^id1\n'
      '  * [x] eggs ^e\n'
      'a note\n'
      '- [ ] eggs again ^id2\n',
    );
    expect(vault.files['Tick/Lists/Work.md'], '- [ ] call ^id3\n');
    expect(vault.files['Notes.md'], '- [ ] not a list\n');
    expect(await step.needed(vault), isFalse);
  });

  test('leaves lists already done, so running it again is safe', () async {
    given({'Tick/Lists/A.md': '- [ ] milk ^m\n'});
    final before = await vault.modified('Tick/Lists/A.md');
    await step.run(vault);
    expect(await vault.modified('Tick/Lists/A.md'), before);
    expect(vault.files['Tick/Lists/A.md'], '- [ ] milk ^m\n');
  });

  test('says what changes', () async {
    given({});
    expect(await step.describe(vault), contains('ID'));
  });
}
