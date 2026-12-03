import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_store_repository.dart';
import 'package:tick/data/local_store_repository.dart';
import 'package:tick/data/store_repository.dart';

/// The same behaviour is checked for every implementation.
void contractTests(
  String name,
  Future<StoreRepository> Function() create, {
  Future<void> Function()? cleanUp,
}) {
  group(name, () {
    late StoreRepository store;
    setUp(() async => store = await create());
    if (cleanUp != null) tearDown(cleanUp);

    test('writes and reads a file', () async {
      await store.write('Inbox.md', '- [ ] milk\n');
      expect(await store.read('Inbox.md'), '- [ ] milk\n');
    });

    test('creates folders when writing', () async {
      await store.write('Lists/Groceries.md', 'eggs');
      expect(await store.read('Lists/Groceries.md'), 'eggs');
    });

    test('replaces a file on a second write', () async {
      await store.write('Inbox.md', 'first');
      await store.write('Inbox.md', 'second');
      expect(await store.read('Inbox.md'), 'second');
    });

    test('keeps unicode text intact', () async {
      await store.write('Inbox.md', '- [ ] café 📅 2026-12-05');
      expect(await store.read('Inbox.md'), '- [ ] café 📅 2026-12-05');
    });

    test('reports whether a file exists', () async {
      expect(await store.exists('Inbox.md'), isFalse);
      await store.write('Inbox.md', '');
      expect(await store.exists('Inbox.md'), isTrue);
    });

    test('throws StoreFileNotFound for a missing file', () async {
      await expectLater(
        store.read('Missing.md'),
        throwsA(isA<StoreFileNotFound>()),
      );
    });

    test('deletes a file, and ignores a missing one', () async {
      await store.write('Inbox.md', 'x');
      await store.delete('Inbox.md');
      expect(await store.exists('Inbox.md'), isFalse);
      await store.delete('Inbox.md'); // no error
    });

    test('lists files directly in a folder, sorted', () async {
      await store.write('Inbox.md', '');
      await store.write('Lists/Work.md', '');
      await store.write('Lists/Groceries.md', '');
      await store.write('Lists/Archive/Old.md', '');

      expect(await store.list(), ['Inbox.md']);
      expect(await store.list('Lists'), [
        'Lists/Groceries.md',
        'Lists/Work.md',
      ]);
    });

    test('leaves hidden files out of listings', () async {
      await store.write('.hidden.md', '');
      await store.write('.tick/commands.yaml', '');
      await store.write('Inbox.md', '');
      expect(await store.list(), ['Inbox.md']);
    });

    test('lists a hidden folder when asked for it by name', () async {
      await store.write('.tick/commands.yaml', '');
      expect(await store.list('.tick'), ['.tick/commands.yaml']);
    });

    test('lists a missing folder as empty', () async {
      expect(await store.list('Nope'), isEmpty);
    });

    test('rejects paths that leave the store', () async {
      expect(() => store.write('../escape.md', ''), throwsArgumentError);
      expect(() => store.read('/etc/passwd'), throwsArgumentError);
      expect(() => store.write('', ''), throwsArgumentError);
    });
  });
}

void main() {
  contractTests(
    'InMemoryStoreRepository',
    () async => InMemoryStoreRepository(),
  );

  late Directory temp;
  contractTests('LocalStoreRepository', () async {
    temp = await Directory.systemTemp.createTemp('tick_store_test');
    return LocalStoreRepository(temp);
  }, cleanUp: () => temp.delete(recursive: true));

  group('LocalStoreRepository on disk', () {
    late Directory temp;
    setUp(() async {
      temp = await Directory.systemTemp.createTemp('tick_store_test');
    });
    tearDown(() => temp.delete(recursive: true));

    test('stores files at the expected paths', () async {
      await LocalStoreRepository(temp).write('Lists/Work.md', 'x');
      expect(File('${temp.path}/Lists/Work.md').readAsStringSync(), 'x');
    });

    test('leaves no temporary file behind after writing', () async {
      await LocalStoreRepository(temp).write('Inbox.md', 'x');
      final names = temp.listSync().map((e) => e.uri.pathSegments.last);
      expect(names, ['Inbox.md']);
    });
  });

  group('normalizeStorePath', () {
    test('trims slashes and empty segments', () {
      expect(normalizeStorePath('Lists//Work.md/'), 'Lists/Work.md');
    });

    test('allows an empty path only when asked', () {
      expect(normalizeStorePath('', allowEmpty: true), '');
      expect(() => normalizeStorePath(''), throwsArgumentError);
    });

    test('rejects absolute paths, . and .. segments and backslashes', () {
      expect(() => normalizeStorePath('/Lists/x'), throwsArgumentError);
      expect(() => normalizeStorePath('Lists/../x'), throwsArgumentError);
      expect(() => normalizeStorePath('./x'), throwsArgumentError);
      expect(() => normalizeStorePath(r'Lists\x'), throwsArgumentError);
    });
  });
}
