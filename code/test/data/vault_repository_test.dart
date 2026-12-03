import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/folder_access.dart';
import 'package:tick/data/folder_vault_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/local_vault_repository.dart';
import 'package:tick/data/vault_repository.dart';

import '../helpers/fake_folder_access.dart';

/// The same behaviour is checked for every implementation.
void contractTests(
  String name,
  Future<VaultRepository> Function() create, {
  Future<void> Function()? cleanUp,
}) {
  group(name, () {
    late VaultRepository vault;
    setUp(() async => vault = await create());
    if (cleanUp != null) tearDown(cleanUp);

    test('writes and reads a file', () async {
      await vault.write('Inbox.md', '- [ ] milk\n');
      expect(await vault.read('Inbox.md'), '- [ ] milk\n');
    });

    test('creates folders when writing', () async {
      await vault.write('Lists/Groceries.md', 'eggs');
      expect(await vault.read('Lists/Groceries.md'), 'eggs');
    });

    test('replaces a file on a second write', () async {
      await vault.write('Inbox.md', 'first');
      await vault.write('Inbox.md', 'second');
      expect(await vault.read('Inbox.md'), 'second');
    });

    test('keeps unicode text intact', () async {
      await vault.write('Inbox.md', '- [ ] café 📅 2026-12-05');
      expect(await vault.read('Inbox.md'), '- [ ] café 📅 2026-12-05');
    });

    test('reports whether a file exists', () async {
      expect(await vault.exists('Inbox.md'), isFalse);
      await vault.write('Inbox.md', '');
      expect(await vault.exists('Inbox.md'), isTrue);
    });

    test('throws VaultFileNotFound for a missing file', () async {
      await expectLater(
        vault.read('Missing.md'),
        throwsA(isA<VaultFileNotFound>()),
      );
    });

    test('deletes a file, and ignores a missing one', () async {
      await vault.write('Inbox.md', 'x');
      await vault.delete('Inbox.md');
      expect(await vault.exists('Inbox.md'), isFalse);
      await vault.delete('Inbox.md'); // no error
    });

    test('lists files directly in a folder, sorted', () async {
      await vault.write('Inbox.md', '');
      await vault.write('Lists/Work.md', '');
      await vault.write('Lists/Groceries.md', '');
      await vault.write('Lists/Archive/Old.md', '');

      expect(await vault.list(), ['Inbox.md']);
      expect(await vault.list('Lists'), [
        'Lists/Groceries.md',
        'Lists/Work.md',
      ]);
    });

    test('leaves hidden files out of listings', () async {
      await vault.write('.hidden.md', '');
      await vault.write('.tick/commands.yaml', '');
      await vault.write('Inbox.md', '');
      expect(await vault.list(), ['Inbox.md']);
    });

    test('lists a hidden folder when asked for it by name', () async {
      await vault.write('.tick/commands.yaml', '');
      expect(await vault.list('.tick'), ['.tick/commands.yaml']);
    });

    test('lists a missing folder as empty', () async {
      expect(await vault.list('Nope'), isEmpty);
    });

    test('gives a modified time while the file exists', () async {
      expect(await vault.modified('Inbox.md'), isNull);
      await vault.write('Inbox.md', 'x');
      expect(await vault.modified('Inbox.md'), isNotNull);
      await vault.delete('Inbox.md');
      expect(await vault.modified('Inbox.md'), isNull);
    });

    test('rejects paths that leave the vault', () async {
      expect(() => vault.write('../escape.md', ''), throwsArgumentError);
      expect(() => vault.read('/etc/passwd'), throwsArgumentError);
      expect(() => vault.write('', ''), throwsArgumentError);
    });
  });
}

void main() {
  contractTests(
    'InMemoryVaultRepository',
    () async => InMemoryVaultRepository(),
  );

  contractTests(
    'FolderVaultRepository',
    () async => FolderVaultRepository(FakeFolderAccess(), 'bookmark'),
  );

  group('FolderVaultRepository', () {
    late FakeFolderAccess folders;
    setUp(() => folders = FakeFolderAccess());

    test('opens the folder once, on first use', () async {
      final vault = FolderVaultRepository(folders, 'b');
      expect(folders.opens, 0);
      await vault.write('Inbox.md', 'x');
      await vault.read('Inbox.md');
      expect(folders.opens, 1);
      expect(folders.folders['b']!.files, {'Inbox.md': 'x'});
    });

    test('keeps a fresh bookmark when iOS gives one', () async {
      folders.fresh['old'] = 'new';
      String? saved;
      final vault = FolderVaultRepository(
        folders,
        'old',
        onBookmarkChanged: (bookmark) async => saved = bookmark,
      );
      await vault.list();
      expect(saved, 'new');
    });

    test('reports an unavailable folder, and tries again later', () async {
      folders.unavailable.add('b');
      final vault = FolderVaultRepository(folders, 'b');
      expect(await vault.available(), isFalse);
      await expectLater(
        vault.read('Inbox.md'),
        throwsA(isA<FolderUnavailable>()),
      );

      folders.unavailable.clear(); // say, iCloud signed back in
      expect(await vault.available(), isTrue);
    });

    test('closes the folder', () async {
      final vault = FolderVaultRepository(folders, 'b');
      await vault.list();
      await vault.close();
      expect(folders.opened, isEmpty);
    });
  });

  group('modified', () {
    test('changes with each save', () async {
      final vault = InMemoryVaultRepository();
      await vault.write('Inbox.md', 'a');
      final first = await vault.modified('Inbox.md');
      await vault.write('Inbox.md', 'b');
      expect(await vault.modified('Inbox.md'), isNot(first));
    });
  });

  late Directory temp;
  contractTests('LocalVaultRepository', () async {
    temp = await Directory.systemTemp.createTemp('tick_vault_test');
    return LocalVaultRepository(temp);
  }, cleanUp: () => temp.delete(recursive: true));

  group('LocalVaultRepository on disk', () {
    late Directory temp;
    setUp(() async {
      temp = await Directory.systemTemp.createTemp('tick_vault_test');
    });
    tearDown(() => temp.delete(recursive: true));

    test('vaults files at the expected paths', () async {
      await LocalVaultRepository(temp).write('Lists/Work.md', 'x');
      expect(File('${temp.path}/Lists/Work.md').readAsStringSync(), 'x');
    });

    test('leaves no temporary file behind after writing', () async {
      await LocalVaultRepository(temp).write('Inbox.md', 'x');
      final names = temp.listSync().map((e) => e.uri.pathSegments.last);
      expect(names, ['Inbox.md']);
    });
  });

  group('normalizeVaultPath', () {
    test('trims slashes and empty segments', () {
      expect(normalizeVaultPath('Lists//Work.md/'), 'Lists/Work.md');
    });

    test('allows an empty path only when asked', () {
      expect(normalizeVaultPath('', allowEmpty: true), '');
      expect(() => normalizeVaultPath(''), throwsArgumentError);
    });

    test('rejects absolute paths, . and .. segments and backslashes', () {
      expect(() => normalizeVaultPath('/Lists/x'), throwsArgumentError);
      expect(() => normalizeVaultPath('Lists/../x'), throwsArgumentError);
      expect(() => normalizeVaultPath('./x'), throwsArgumentError);
      expect(() => normalizeVaultPath(r'Lists\x'), throwsArgumentError);
    });
  });
}
