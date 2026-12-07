import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/task_list_format.dart';

void main() {
  group('round trip', () {
    // each of these must come back unchanged when parsed and written again
    const samples = {
      'empty': '',
      'tasks': '- [ ] milk\n- [x] eggs\n',
      'no final line break': '- [ ] milk\n- [x] eggs',
      'windows line breaks': '- [ ] milk\r\n- [x] eggs\r\n',
      'frontmatter, heading and notes':
          '---\nid: 01JE\ncreated: 2026-12-03\n---\n\n'
          '# Groceries\n\nFrom the market.\n\n- [ ] milk\n- [x] eggs\n',
      'other bullets, capital X, indents and odd spacing':
          '* [ ] one\n+ [X] two\n  - [ ] nested\n-   [ ] wide\n- [ ]no gap\n',
      'empty task': '- [ ]\n- [ ] \n',
      'plain list items and other text':
          '- not a task\n1. numbered\n> quote\n- [?] unknown box\n',
      'unicode': '- [ ] café 📅 2026-12-05 #errands\n',
      'times':
          '- [ ] milk [added:: 2026-12-03T14:32]\n'
          '- [x] eggs [added:: 2026-12-01T08:00] [updated:: 2026-12-02T09:10]\n',
      'times spaced oddly': '- [ ] milk  [added::2026-12-03T14:32 ]  \n',
      'other fields': '- [ ] milk [due:: 2026-12-05] [added:: soon]\n',
    };

    for (final MapEntry(key: name, value: source) in samples.entries) {
      test(name, () {
        expect(TaskList.parse(source).toMarkdown(), source);
      });
    }
  });

  group('items', () {
    test('reads text and done state in order', () {
      final list = TaskList.parse('- [ ] milk\n- [x] eggs\n* [X] bread\n');
      expect(list.items, const [
        TaskItem('milk'),
        TaskItem('eggs', done: true),
        TaskItem('bread', done: true),
      ]);
    });

    test('skips everything that is not a task', () {
      final list = TaskList.parse(
        '# Title\n\nSome notes.\n- plain bullet\n- [ ] the task\n',
      );
      expect(list.items, const [TaskItem('the task')]);
    });

    test('ignores task-like lines in frontmatter', () {
      final list = TaskList.parse(
        '---\nnote: - [ ] not a task\n---\n- [ ] a\n',
      );
      expect(list.items, const [TaskItem('a')]);
    });

    test('ignores task-like lines in code blocks', () {
      final list = TaskList.parse('```\n- [ ] example\n```\n- [ ] real\n');
      expect(list.items, const [TaskItem('real')]);
    });

    test('an unclosed --- at the top is not frontmatter', () {
      final list = TaskList.parse('---\n- [ ] a\n');
      expect(list.items, const [TaskItem('a')]);
    });
  });

  group('addItem', () {
    test('adds to the bottom of the tasks', () {
      final list = TaskList.parse('- [ ] milk\n').addItem('eggs');
      expect(list.toMarkdown(), '- [ ] milk\n- [ ] eggs\n');
    });

    test('adds after the last task, before notes that follow', () {
      final list = TaskList.parse(
        '# Groceries\n- [ ] milk\n\n## Notes\nShop on Friday.\n',
      ).addItem('eggs');
      expect(
        list.toMarkdown(),
        '# Groceries\n- [ ] milk\n- [ ] eggs\n\n## Notes\nShop on Friday.\n',
      );
    });

    test('starts a new file with a final line break', () {
      expect(TaskList.empty().addItem('milk').toMarkdown(), '- [ ] milk\n');
    });

    test('adds at the end when there are no tasks yet', () {
      final list = TaskList.parse('---\nid: 1\n---\n# Inbox\n').addItem('a');
      expect(list.toMarkdown(), '---\nid: 1\n---\n# Inbox\n- [ ] a\n');
    });

    test('keeps a missing final line break missing', () {
      final list = TaskList.parse('- [ ] milk').addItem('eggs');
      expect(list.toMarkdown(), '- [ ] milk\n- [ ] eggs');
    });

    test('keeps windows line breaks', () {
      final list = TaskList.parse('- [ ] milk\r\n').addItem('eggs');
      expect(list.toMarkdown(), '- [ ] milk\r\n- [ ] eggs\r\n');
    });

    test('turns line breaks in the text into spaces and trims it', () {
      final list = TaskList.empty().addItem('  buy\nmilk\r\n ');
      expect(list.items, const [TaskItem('buy milk')]);
    });

    test('leaves the original list unchanged', () {
      final original = TaskList.parse('- [ ] milk\n');
      original.addItem('eggs');
      expect(original.toMarkdown(), '- [ ] milk\n');
    });
  });

  group('setDone', () {
    test('checks and unchecks an item', () {
      final list = TaskList.parse('- [ ] milk\n- [x] eggs\n');
      expect(list.setDone(0, true).toMarkdown(), '- [x] milk\n- [x] eggs\n');
      expect(list.setDone(1, false).toMarkdown(), '- [ ] milk\n- [ ] eggs\n');
    });

    test('keeps the line as written when nothing changes', () {
      final list = TaskList.parse('* [X]  eggs\n');
      expect(list.setDone(0, true).toMarkdown(), '* [X]  eggs\n');
    });

    test('keeps indents and bullets', () {
      final list = TaskList.parse('  * [ ] nested\n');
      expect(list.setDone(0, true).toMarkdown(), '  * [x] nested\n');
    });

    test('counts only tasks when numbering items', () {
      final list = TaskList.parse('# T\n- note\n- [ ] a\n\n- [ ] b\n');
      expect(
        list.setDone(1, true).toMarkdown(),
        '# T\n- note\n- [ ] a\n\n- [x] b\n',
      );
    });

    test('throws for an item that does not exist', () {
      expect(
        () => TaskList.parse('- [ ] a\n').setDone(1, true),
        throwsRangeError,
      );
    });
  });

  group('removeItem', () {
    test('removes only that line', () {
      final list = TaskList.parse('# T\n- [ ] a\n- [ ] b\n- [ ] c\n');
      expect(list.removeItem(1).toMarkdown(), '# T\n- [ ] a\n- [ ] c\n');
    });

    test('throws for an item that does not exist', () {
      expect(() => TaskList.empty().removeItem(0), throwsRangeError);
    });
  });

  group('insertItem', () {
    test('puts an item back where it was removed', () {
      final list = TaskList.parse('# T\n- [ ] a\n- [x] b\n- [ ] c\n');
      final removed = list.removeItem(1);
      expect(
        removed.insertItem(1, const TaskItem('b', done: true)).toMarkdown(),
        '# T\n- [ ] a\n- [x] b\n- [ ] c\n',
      );
    });

    test('adds after the last task when the index is past the end', () {
      final list = TaskList.parse('- [ ] a\n\nnotes\n');
      expect(
        list.insertItem(5, const TaskItem('b')).toMarkdown(),
        '- [ ] a\n- [ ] b\n\nnotes\n',
      );
    });

    test('creates the first line of an empty list', () {
      expect(
        TaskList.empty().insertItem(0, const TaskItem('a')).toMarkdown(),
        '- [ ] a\n',
      );
    });
  });

  group('editItem', () {
    test('changes the text, keeping indent, bullet and box', () {
      final list = TaskList.parse('# T\n  * [X] eggs\n');
      expect(
        list.editItem(0, 'ten eggs').toMarkdown(),
        '# T\n  * [X] ten eggs\n',
      );
    });

    test('turns line breaks into spaces and trims', () {
      final list = TaskList.parse('- [ ] a\n');
      expect(list.editItem(0, ' b\nc ').items, const [TaskItem('b c')]);
    });

    test('throws for an item that does not exist', () {
      expect(() => TaskList.empty().editItem(0, 'a'), throwsRangeError);
    });
  });
  group('times', () {
    final added = DateTime(2026, 12, 1, 8);
    final updated = DateTime(2026, 12, 2, 9, 10);

    test('reads added and updated, leaving them out of the text', () {
      final list = TaskList.parse(
        '- [x] eggs #shop [added:: 2026-12-01T08:00] [updated:: 2026-12-02T09:10]\n',
      );
      expect(list.items, [
        TaskItem('eggs #shop', done: true, added: added, updated: updated),
      ]);
    });

    test('leaves fields it does not know, or cannot read, in the text', () {
      final list = TaskList.parse('- [ ] milk [due:: friday] [added:: soon]\n');
      expect(list.items, const [
        TaskItem('milk [due:: friday] [added:: soon]'),
      ]);
    });

    test('a new item gets the time it was added', () {
      expect(
        TaskList.empty().addItem('milk', now: added).toMarkdown(),
        '- [ ] milk [added:: 2026-12-01T08:00]\n',
      );
    });

    test('an edit keeps added and sets updated', () {
      final list = TaskList.parse('- [ ] milk [added:: 2026-12-01T08:00]\n');
      expect(
        list.editItem(0, 'oat milk', now: updated).toMarkdown(),
        '- [ ] oat milk [added:: 2026-12-01T08:00] [updated:: 2026-12-02T09:10]\n',
      );
    });

    test('a change keeps fields it does not know', () {
      final list = TaskList.parse('- [ ] milk [due:: friday]\n');
      expect(
        list.setDone(0, true, now: updated).toMarkdown(),
        '- [x] milk [due:: friday] [updated:: 2026-12-02T09:10]\n',
      );
    });

    test('checking off sets updated, unless nothing changed', () {
      final list = TaskList.parse('- [ ] milk\n');
      expect(
        list.setDone(0, true, now: updated).toMarkdown(),
        '- [x] milk [updated:: 2026-12-02T09:10]\n',
      );
      expect(list.setDone(0, false, now: updated).toMarkdown(), '- [ ] milk\n');
    });

    test('lineOf and insertLine put a line back exactly', () {
      final list = TaskList.parse(
        '- [ ] a\n  * [X] b [added:: 2026-12-01T08:00]\n',
      );
      final line = list.lineOf(1);
      expect(
        list.removeItem(1).insertLine(1, line).toMarkdown(),
        list.toMarkdown(),
      );
      expect(() => list.insertLine(0, 'not a task'), throwsArgumentError);
    });
  });

  group('frontmatter', () {
    String set(String source, String key, String? value) =>
        TaskList.parse(source).setProperty(key, value).toMarkdown();

    test('reads properties', () {
      final list = TaskList.parse(
        '---\ntags: [home, food]\ntick-hide-done: true\n---\n- [ ] milk\n',
      );
      expect(list.properties['tick-hide-done'], isTrue);
      expect(list.properties['tags'], ['home', 'food']);
    });

    test('has none without frontmatter, or with broken YAML', () {
      expect(TaskList.parse('- [ ] milk\n').properties, isEmpty);
      expect(TaskList.parse('---\n: [\n---\n').properties, isEmpty);
      expect(TaskList.parse('---\njust text\n---\n').properties, isEmpty);
    });

    test('adds frontmatter to a file without it', () {
      expect(
        set('- [ ] milk\n', 'tick-hide-done', 'true'),
        '---\ntick-hide-done: true\n---\n- [ ] milk\n',
      );
      expect(
        set('', 'tick-hide-done', 'true'),
        '---\ntick-hide-done: true\n---\n',
      );
    });

    test('adds a property after the others, keeping them as written', () {
      expect(
        set('---\ntags:   [home]  # mine\n---\n- [ ] milk\n', 'tick-x', 'true'),
        '---\ntags:   [home]  # mine\ntick-x: true\n---\n- [ ] milk\n',
      );
    });

    test('replaces a property, and the lines continuing it', () {
      expect(
        set(
          '---\ntick-x:\n  - a\n  - b\ntags: [home]\n---\n',
          'tick-x',
          'true',
        ),
        '---\ntick-x: true\ntags: [home]\n---\n',
      );
      expect(
        set('---\ntick-x:\n- a\n- b\n---\n', 'tick-x', '[c]'),
        '---\ntick-x: [c]\n---\n',
      );
    });

    test('removes a property, and frontmatter left empty', () {
      expect(
        set('---\ntags: [home]\ntick-x: true\n---\n', 'tick-x', null),
        '---\ntags: [home]\n---\n',
      );
      expect(
        set('---\ntick-x: true\n---\n- [ ] milk\n', 'tick-x', null),
        '- [ ] milk\n',
      );
    });

    test('removing a property that isn\'t there changes nothing', () {
      for (final source in ['- [ ] milk\n', '---\ntags: [a]\n---\n']) {
        expect(set(source, 'tick-x', null), source);
      }
    });

    test('only matches the whole key', () {
      expect(
        set('---\ntick-x-more: 1\n---\n', 'tick-x', 'true'),
        '---\ntick-x-more: 1\ntick-x: true\n---\n',
      );
    });

    test('keeps Windows line breaks', () {
      expect(
        set('- [ ] milk\r\n', 'tick-x', 'true'),
        '---\r\ntick-x: true\r\n---\r\n- [ ] milk\r\n',
      );
    });

    test('items are numbered the same with frontmatter added', () {
      final list = TaskList.parse('- [ ] milk\n- [ ] eggs\n')
          .setProperty('tick-x', 'true')
          .setDone(1, true);
      expect(list.items.last, const TaskItem('eggs', done: true));
    });
  });

  group('IDs', () {
    test('reads the block ID ending a line, apart from the text', () {
      final list = TaskList.parse(
        '- [ ] milk ^m1\n'
        '- [x] eggs [added:: 2026-11-01T08:00] ^e-2\n'
        '- [ ] ^bare\n'
        '- [ ] price is 2^3\n'
        '- [ ] no id\n',
      );
      expect(list.items, [
        const TaskItem('milk', id: 'm1'),
        TaskItem(
          'eggs',
          done: true,
          added: DateTime(2026, 11, 1, 8),
          id: 'e-2',
        ),
        const TaskItem('', id: 'bare'),
        const TaskItem('price is 2^3'),
        const TaskItem('no id'),
      ]);
    });

    test('finds an item by ID', () {
      final list = TaskList.parse('- [ ] milk ^m\n- [ ] eggs ^e\n');
      expect(list.indexOf('e'), 1);
      expect(list.indexOf('x'), -1);
    });

    test('needs IDs while an item has none, or shares one above it', () {
      expect(TaskList.parse('- [ ] milk ^m\n# note\n').needsIds, isFalse);
      expect(TaskList.parse('- [ ] milk\n').needsIds, isTrue);
      expect(TaskList.parse('- [ ] a ^m\n- [ ] b ^m\n').needsIds, isTrue);
      expect(TaskList.empty().needsIds, isFalse);
    });

    test('gives IDs only where needed, touching nothing else', () {
      var count = 0;
      final list = TaskList.parse(
        '# Shop\n'
        '* [x] milk [due:: soon]  \n'
        '- [ ] eggs ^e\n'
        '- [ ]\n'
        '- [ ] eggs copy ^e\n',
      ).withIds(() => 'id${++count}');
      expect(
        list.toMarkdown(),
        '# Shop\n'
        '* [x] milk [due:: soon] ^id1\n'
        '- [ ] eggs ^e\n'
        '- [ ] ^id2\n'
        '- [ ] eggs copy ^id3\n',
      );
    });

    test('passes over IDs already in the list', () {
      final ids = ['e', 'e', 'new'].iterator;
      final list = TaskList.parse('- [ ] eggs ^e\n- [ ] milk\n')
          .withIds(() => (ids..moveNext()).current);
      expect(list.items.last.id, 'new');
    });

    test('an edit or tick keeps the ID at the end', () {
      final list = TaskList.parse('- [ ] milk [added:: 2026-11-01T08:00] ^m\n')
          .editItem(0, 'oat milk', now: DateTime(2026, 12, 3, 9, 30))
          .setDone(0, true, now: DateTime(2026, 12, 3, 9, 31));
      expect(
        list.toMarkdown(),
        '- [x] oat milk [added:: 2026-11-01T08:00] '
        '[updated:: 2026-12-03T09:31] ^m\n',
      );
    });

    test('a new item is written with its ID', () {
      expect(
        TaskList.empty().addItem('milk', id: 'm').toMarkdown(),
        '- [ ] milk ^m\n',
      );
    });

    test('random IDs are 6 lowercase letters and digits', () {
      for (var i = 0; i < 50; i++) {
        expect(TaskList.randomId(), matches(RegExp(r'^[a-z0-9]{6}$')));
      }
    });
  });
}
