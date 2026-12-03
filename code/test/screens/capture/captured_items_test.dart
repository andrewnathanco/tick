import 'package:flutter_test/flutter_test.dart';
import 'package:tick/screens/capture/captured_items.dart';

void main() {
  test('one line is one item, trimmed', () {
    expect(capturedItems('  buy milk  '), ['buy milk']);
  });

  test('each non-empty line is an item, in order', () {
    expect(capturedItems('milk\n\neggs\r\n  \nbread\n'), [
      'milk',
      'eggs',
      'bread',
    ]);
  });

  test('blank text has no items', () {
    expect(capturedItems(''), isEmpty);
    expect(capturedItems(' \n \n'), isEmpty);
  });

  test('strips bullets, numbers and checkboxes from pasted lists', () {
    expect(
      capturedItems(
        '- milk\n* eggs\n+ bread\n1. jam\n2) tea\n- [ ] rice\n- [x] oil',
      ),
      ['milk', 'eggs', 'bread', 'jam', 'tea', 'rice', 'oil'],
    );
  });

  test('keeps dashes and numbers that are part of the text', () {
    expect(capturedItems('-5 degrees tonight\n3 eggs\nre-read notes'), [
      '-5 degrees tonight',
      '3 eggs',
      're-read notes',
    ]);
  });
}
