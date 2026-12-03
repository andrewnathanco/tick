import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/local_vault_repository.dart';
import 'package:tick/data/vault_repository.dart';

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
