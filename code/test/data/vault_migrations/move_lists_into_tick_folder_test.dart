import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/vault_migrations/move_lists_into_tick_folder.dart';

void main() {
  const step = MoveListsIntoTickFolder();
  const commandsPath = '.tick/commands.json';
  const listsPath = '.tick/lists.json';

  late InMemoryVaultRepository vault;

  void given(Map<String, String> files) =>
      vault = InMemoryVaultRepository(files);

  String commandTo(String list) => jsonEncode({
    'commands': [
      {
        'id': 'a',
        'name': 'A',
        'chain': [1],
        'emoji': '⭐',
        'action': {'type': 'openList', 'list': list},
      },
    ],
  });

  Object? commandList() =>
      (jsonDecode(vault.files[commandsPath]!)
          as Map)['commands'][0]['action']['list'];

  Map<String, Object?> listsJson() =>
      jsonDecode(vault.files[listsPath]!) as Map<String, Object?>;

  group('needed', () {
    test('for lists in the old places', () async {
      given({'Inbox.md': ''});
      expect(await step.needed(vault), isTrue);
      given({'Lists/Groceries.md': ''});
      expect(await step.needed(vault), isTrue);
    });

    test('for settings pointing at the old places', () async {
      given({commandsPath: commandTo('Inbox.md')});
      expect(await step.needed(vault), isTrue);
    });

    test('not for a vault already laid out this way, or empty', () async {
      given({
        'Tick/Lists/Inbox.md': '',
        commandsPath: commandTo('Tick/Lists/Inbox.md'),
      });
      expect(await step.needed(vault), isFalse);
      given({});
      expect(await step.needed(vault), isFalse);
    });

    test('not for files in Lists that aren\'t lists', () async {
      given({'Lists/photo.png': ''});
      expect(await step.needed(vault), isFalse);
    });
  });

  group('describe', () {
    test('names what moves', () async {
      given({'Inbox.md': '', 'Lists/Groceries.md': '', 'Lists/Work.md': ''});
      expect(
        await step.describe(vault),
        'Inbox.md and the 2 lists in Lists/ (Groceries, Work) move into '
        'Tick/Lists.',
      );
    });

    test('names a few lists, and counts the rest', () async {
      given({for (final name in 'ABCDE'.split('')) 'Lists/$name.md': ''});
      expect(
        await step.describe(vault),
        'the 5 lists in Lists/ (A, B, C and 2 more) move into Tick/Lists.',
      );
    });

    test('says when only settings change', () async {
      given({commandsPath: commandTo('Inbox.md')});
      expect(await step.describe(vault), contains('Commands and settings'));
    });
  });

  group('run', () {
    test('moves the Inbox and lists, as they were', () async {
      given({
        'Inbox.md': '- [ ] milk\n',
        'Lists/Groceries.md': '---\ntags: [home]\n---\n- [x] eggs\n',
        'Lists/photo.png': 'png',
        'Notes/Ideas.md': 'mine',
      });
      await step.run(vault);

      expect(vault.files, {
        'Tick/Lists/Inbox.md': '- [ ] milk\n',
        'Tick/Lists/Groceries.md': '---\ntags: [home]\n---\n- [x] eggs\n',
        'Lists/photo.png': 'png',
        'Notes/Ideas.md': 'mine',
      });
    });

    test('points commands and list settings at the new places', () async {
      given({
        'Lists/Groceries.md': '',
        commandsPath: commandTo('Lists/Groceries.md'),
        listsPath: jsonEncode({
          'defaultList': 'Lists/Groceries.md',
          'lists': {
            'Lists/Groceries.md': {
              'filter': {'done': 'hide'},
            },
          },
        }),
      });
      await step.run(vault);

      expect(commandList(), 'Tick/Lists/Groceries.md');
      expect(listsJson(), {
        'defaultList': 'Tick/Lists/Groceries.md',
        'lists': {
          'Tick/Lists/Groceries.md': {
            'filter': {'done': 'hide'},
          },
        },
      });
    });

    test('also updates paths to lists with no file', () async {
      // an Inbox nothing was ever added to, and a list deleted elsewhere
      given({
        commandsPath: commandTo('Inbox.md'),
        listsPath: '{"defaultList": "Lists/Gone.md"}',
      });
      await step.run(vault);

      expect(commandList(), 'Tick/Lists/Inbox.md');
      expect(listsJson()['defaultList'], 'Tick/Lists/Gone.md');
    });

    test('never overwrites a different file already there', () async {
      given({
        'Inbox.md': '- [ ] old\n',
        'Tick/Lists/Inbox.md': '- [ ] new\n',
        commandsPath: commandTo('Inbox.md'),
      });
      await step.run(vault);

      expect(vault.files['Tick/Lists/Inbox.md'], '- [ ] new\n');
      expect(vault.files['Tick/Lists/Inbox 2.md'], '- [ ] old\n');
      expect(vault.files.containsKey('Inbox.md'), isFalse);
      expect(commandList(), 'Tick/Lists/Inbox 2.md');
    });

    test('running it again after it was cut off changes nothing', () async {
      // copied, settings updated, old file not yet deleted
      given({
        'Lists/Groceries.md': '- [ ] eggs\n',
        'Tick/Lists/Groceries.md': '- [ ] eggs\n',
        commandsPath: commandTo('Tick/Lists/Groceries.md'),
      });
      await step.run(vault);

      expect(vault.files.keys.toSet(), {
        'Tick/Lists/Groceries.md',
        commandsPath,
      });
      expect(commandList(), 'Tick/Lists/Groceries.md');
    });

    test('leaves paths elsewhere alone', () async {
      given({commandsPath: commandTo('Projects/Plan.md')});
      await step.run(vault);
      expect(commandList(), 'Projects/Plan.md');
    });
  });
}
