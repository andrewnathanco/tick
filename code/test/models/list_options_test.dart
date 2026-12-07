import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/task_list_format.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/models/list_options.dart';
import 'package:tick/models/list_ref.dart';

void main() {
  ListOptions of(String file) => ListOptions.of(TaskList.parse(file));

  group('icon', () {
    test('reads an icon by name, or else an emoji', () {
      expect(of('---\ntick-icon: cart\n---\n').icon, const IconSymbol('cart'));
      expect(of('---\ntick-icon: "🛒"\n---\n').icon, const EmojiSymbol('🛒'));
      expect(of('---\ntick-icon: 🛒\n---\n').icon, const EmojiSymbol('🛒'));
    });

    test('keeps only the first character of other text', () {
      expect(of('---\ntick-icon: hello\n---\n').icon, const EmojiSymbol('h'));
      expect(
        of('---\ntick-icon: "👨‍👩‍👧 family"\n---\n').icon,
        const EmojiSymbol('👨‍👩‍👧'),
      );
    });

    test('is null when missing, empty or not text', () {
      expect(of('- [ ] milk\n').icon, isNull);
      expect(of('---\ntick-icon: ""\n---\n').icon, isNull);
      expect(of('---\ntick-icon: 3\n---\n').icon, isNull);
      expect(of('---\ntick-icon: [a]\n---\n').icon, isNull);
    });

    test('writes an icon by name and an emoji quoted', () {
      expect(ListOptions.writeIcon(const IconSymbol('cart')), 'cart');
      expect(ListOptions.writeIcon(const EmojiSymbol('🛒')), '"🛒"');
    });

    test('a list without one shows the default', () {
      const groceries = ListRef(
        path: 'Tick/Lists/Groceries.md',
        name: 'Groceries',
      );
      expect(
        const ListOptions().iconFor(ListRef.inbox),
        const IconSymbol('inbox'),
      );
      expect(const ListOptions().iconFor(groceries), const IconSymbol('list'));
      expect(
        const ListOptions(icon: EmojiSymbol('🛒')).iconFor(groceries),
        const EmojiSymbol('🛒'),
      );
    });
  });
}
