import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/data/folder_access.dart';
import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/models/vault.dart';

import '../helpers/fake_folder_access.dart';

void main() {
  late Directory temp;
  late VaultsRepository vaults;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('tick_vaults_test');
    vaults = VaultsRepository(Directory('${temp.path}/Vaults'));
  });
  tearDown(() => temp.delete(recursive: true));

  List<String> names(List<Vault> list) => [for (final s in list) s.name];

  test('lists nothing before any vault exists', () async {
    expect(await vaults.list(), isEmpty);
  });

  test('creates a vault folder with an empty Inbox', () async {
    final vault = await vaults.create(' Personal ');
    expect(vault.id, 'Personal');
    expect(vault.name, 'Personal');
    expect(
      File('${temp.path}/Vaults/Personal/Tick/Lists/Inbox.md')
          .readAsStringSync(),
      '',
    );
  });

  test('a new vault is on the current layout version', () async {
    final vault = await vaults.create('Personal');
    final layout = VaultLayout(vaults.filesOf(vault));
    expect(await layout.version(), layout.current);
  });

  test('lists vault folders by name, ignoring case', () async {
    await vaults.create('work');
    await vaults.create('Personal');
    await vaults.create('Recipes');
    expect(names(await vaults.list()), ['Personal', 'Recipes', 'work']);
  });

  test('leaves out hidden folders and loose files', () async {
    await vaults.create('Personal');
    Directory('${temp.path}/Vaults/.trash').createSync();
    File('${temp.path}/Vaults/notes.md').writeAsStringSync('');
    expect(names(await vaults.list()), ['Personal']);
  });

  test('rejects a name already used, ignoring case', () async {
    await vaults.create('Personal');
    await expectLater(vaults.create('personal'), throwsA(isA<ArgumentError>()));
  });

  test('rejects empty, hidden and path-like names', () async {
    for (final name in ['', '  ', '.hidden', 'a/b', r'a\b']) {
      await expectLater(
        vaults.create(name),
        throwsA(isA<ArgumentError>()),
        reason: 'name "$name"',
      );
    }
  });

  group('delete', () {
    test('removes the vault folder and everything in it', () async {
      final vault = await vaults.create('Personal');
      await vaults
          .filesOf(vault)
          .write('Tick/Lists/Groceries.md', '- [ ] milk\n');
      await vaults.create('Work');

      await vaults.delete(vault);

      expect(Directory('${temp.path}/Vaults/Personal').existsSync(), isFalse);
      expect(names(await vaults.list()), ['Work']);
    });

    test('does nothing for a vault that is already gone', () async {
      await vaults.delete(const Vault(id: 'Missing', name: 'Missing'));
    });

    test('refuses ids that could reach outside the vault folder', () async {
      final outside = File('${temp.path}/keep.md')..writeAsStringSync('x');
      for (final id in ['', ' ', '..', '.', '../Vaults', 'a/b', r'a\b']) {
        await expectLater(
          vaults.delete(Vault(id: id, name: id)),
          throwsA(isA<ArgumentError>()),
          reason: 'id "$id"',
        );
      }
      expect(outside.existsSync(), isTrue);
    });
  });

  test('gives access to a vault\'s files', () async {
    final vault = await vaults.create('Personal');
    final files = vaults.filesOf(vault);
    await files.write('Tick/Lists/Groceries.md', '- [ ] milk\n');
    expect(await files.list('Tick/Lists'), [
      'Tick/Lists/Groceries.md',
      'Tick/Lists/Inbox.md',
    ]);
    expect(await files.read('Tick/Lists/Groceries.md'), '- [ ] milk\n');
  });

  group('pickStartVault', () {
    const personal = Vault(id: 'Personal', name: 'Personal');
    const work = Vault(id: 'Work', name: 'Work');

    test('opens the vault used last', () {
      expect(pickStartVault([personal, work], 'Work'), work);
      expect(pickStartVault([personal], 'Personal'), personal);
    });

    test('opens the only vault when none is remembered, or it is gone', () {
      expect(pickStartVault([personal], null), personal);
      expect(pickStartVault([personal], 'Deleted'), personal);
    });

    test('asks when there are several and none is remembered', () {
      expect(pickStartVault([personal, work], null), isNull);
      expect(pickStartVault([personal, work], 'Deleted'), isNull);
    });
  });

  group('linked vaults', () {
    late FakeFolderAccess folders;
    late DeviceSettingsRepository device;

    setUp(() {
      folders = FakeFolderAccess();
      device = DeviceSettingsRepository(File('${temp.path}/settings.json'));
      vaults = VaultsRepository(
        Directory('${temp.path}/Vaults'),
        folders: folders,
        device: device,
      );
    });

    test('can\'t link without folder access', () async {
      final plain = VaultsRepository(Directory('${temp.path}/Vaults'));
      expect(plain.canLink, isFalse);
      await expectLater(plain.link(), throwsStateError);
    });

    test('links a picked folder, listed with the others by name', () async {
      await vaults.create('Personal');
      folders.nextPick = (name: 'Notes', bookmark: 'b');

      final notes = (await vaults.link())!;

      expect(notes.isLinked, isTrue);
      expect(notes.id, startsWith(Vault.linkedPrefix));
      expect((await vaults.list()).map((v) => v.name), ['Notes', 'Personal']);
      expect(await device.readLinkedVaults(), [
        isA<Vault>().having((v) => v.bookmark, 'bookmark', 'b'),
      ]);
    });

    test('adds nothing when the picker is cancelled', () async {
      expect(await vaults.link(), isNull);
      expect(await vaults.list(), isEmpty);
    });

    test('reads and writes the linked folder', () async {
      folders.nextPick = (name: 'Notes', bookmark: 'b');
      final notes = (await vaults.link())!;

      await vaults.filesOf(notes).write('Tick/Lists/Inbox.md', '- [ ] milk\n');

      expect(folders.folders['b']!.files, {
        'Tick/Lists/Inbox.md': '- [ ] milk\n',
      });
      expect(Directory('${temp.path}/Vaults').existsSync(), isFalse);
    });

    test('removing only forgets the folder, keeping its files', () async {
      folders.nextPick = (name: 'Notes', bookmark: 'b');
      final notes = (await vaults.link())!;
      await vaults.filesOf(notes).write('Tick/Lists/Inbox.md', 'x');

      await vaults.delete(notes);

      expect(await vaults.list(), isEmpty);
      expect(folders.folders['b']!.files, {'Tick/Lists/Inbox.md': 'x'});
      expect(folders.opened, isEmpty); // let go of
    });

    test('saves a fresh bookmark when iOS gives one', () async {
      folders.nextPick = (name: 'Notes', bookmark: 'old');
      final notes = (await vaults.link())!;
      folders.fresh['old'] = 'new';

      await vaults.filesOf(notes).list();

      expect((await device.readLinkedVaults()).single.bookmark, 'new');
    });

    test('tells whether a linked folder can be reached', () async {
      folders.nextPick = (name: 'Notes', bookmark: 'b');
      final notes = (await vaults.link())!;
      expect(await vaults.isAvailable(notes), isTrue);

      final gone = Vault(id: 'linked:x', name: 'Gone', bookmark: 'gone');
      folders.unavailable.add('gone');
      expect(await vaults.isAvailable(gone), isFalse);
      await expectLater(
        vaults.filesOf(gone).read('Tick/Lists/Inbox.md'),
        throwsA(isA<FolderUnavailable>()),
      );
    });

    test('a vault in Tick is available while its folder exists', () async {
      final personal = await vaults.create('Personal');
      expect(await vaults.isAvailable(personal), isTrue);
      await vaults.delete(personal);
      expect(await vaults.isAvailable(personal), isFalse);
    });
  });
}
