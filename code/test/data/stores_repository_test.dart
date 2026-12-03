import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/stores_repository.dart';
import 'package:tick/models/store.dart';

void main() {
  late Directory temp;
  late StoresRepository stores;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('tick_stores_test');
    stores = StoresRepository(Directory('${temp.path}/Stores'));
  });
  tearDown(() => temp.delete(recursive: true));

  List<String> names(List<Store> list) => [for (final s in list) s.name];

  test('lists nothing before any store exists', () async {
    expect(await stores.list(), isEmpty);
  });

  test('creates a store folder with an empty Inbox', () async {
    final store = await stores.create(' Personal ');
    expect(store.id, 'Personal');
    expect(store.name, 'Personal');
    expect(
      File('${temp.path}/Stores/Personal/Inbox.md').readAsStringSync(),
      '',
    );
  });

  test('lists store folders by name, ignoring case', () async {
    await stores.create('work');
    await stores.create('Personal');
    await stores.create('Recipes');
    expect(names(await stores.list()), ['Personal', 'Recipes', 'work']);
  });

  test('leaves out hidden folders and loose files', () async {
    await stores.create('Personal');
    Directory('${temp.path}/Stores/.trash').createSync();
    File('${temp.path}/Stores/notes.md').writeAsStringSync('');
    expect(names(await stores.list()), ['Personal']);
  });

  test('rejects a name already used, ignoring case', () async {
    await stores.create('Personal');
    await expectLater(stores.create('personal'), throwsA(isA<ArgumentError>()));
  });

  test('rejects empty, hidden and path-like names', () async {
    for (final name in ['', '  ', '.hidden', 'a/b', r'a\b']) {
      await expectLater(
        stores.create(name),
        throwsA(isA<ArgumentError>()),
        reason: 'name "$name"',
      );
    }
  });

  test('gives access to a store\'s files', () async {
    final store = await stores.create('Personal');
    final files = stores.filesOf(store);
    await files.write('Lists/Groceries.md', '- [ ] milk\n');
    expect(await files.list(), ['Inbox.md']);
    expect(await files.read('Lists/Groceries.md'), '- [ ] milk\n');
  });
}
