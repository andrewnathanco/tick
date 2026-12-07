import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/models/pad_feel.dart';
import 'package:tick/models/vault.dart';

void main() {
  late Directory folder;
  late File file;
  late DeviceSettingsRepository settings;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('tick_device_settings');
    file = File('${folder.path}/settings.json');
    settings = DeviceSettingsRepository(file);
  });
  tearDown(() => folder.delete(recursive: true));

  test('uses the defaults without a file', () async {
    expect(await settings.readPadFeel(), const PadFeel());
  });

  test('saves and reads back the pad feel', () async {
    const feel = PadFeel(
      hold: Duration(milliseconds: 120),
      lockIn: Duration(milliseconds: 600),
      open: Duration(milliseconds: 0),
    );
    await settings.writePadFeel(feel);

    expect(await settings.readPadFeel(), feel);
    expect(await file.readAsString(), contains('"lockInMs": 600'));
  });

  test('keeps other keys when saving', () async {
    await file.writeAsString('{"theme": "dark"}');
    await settings.writePadFeel(const PadFeel());
    expect(await file.readAsString(), contains('"theme"'));
  });

  test('brings saved values back within range', () async {
    await file.writeAsString('{"pad": {"holdMs": -5, "lockInMs": 99999}}');
    final feel = await settings.readPadFeel();

    expect(feel.hold, Duration.zero);
    expect(feel.lockIn, const Duration(milliseconds: 2000));
    expect(feel.open, PadFeel.defaultOpen); // missing: default
  });

  test('ignores a broken file', () async {
    await file.writeAsString('{nope');
    expect(await settings.readPadFeel(), const PadFeel());
  });

  test('saves and reads back the layer hold', () async {
    await settings.writePadFeel(
      const PadFeel(layer: Duration(milliseconds: 250)),
    );
    expect(
      (await settings.readPadFeel()).layer,
      const Duration(milliseconds: 250),
    );
    expect(file.readAsStringSync(), contains('"layerMs": 250'));
  });

  group('theme mode', () {
    test('follows the system without a file, or for anything else', () async {
      expect(await settings.readThemeMode(), ThemeMode.system);
      file.writeAsStringSync('{"themeMode": "purple"}');
      expect(await settings.readThemeMode(), ThemeMode.system);
    });

    test('saves and reads back, keeping the pad feel', () async {
      await settings.writePadFeel(
        const PadFeel(hold: Duration(milliseconds: 50)),
      );
      await settings.writeThemeMode(ThemeMode.dark);
      expect(await settings.readThemeMode(), ThemeMode.dark);
      expect(
        (await settings.readPadFeel()).hold,
        const Duration(milliseconds: 50),
      );
    });
  });

  group('last vault', () {
    test('is none without a file, or when not a name', () async {
      expect(await settings.readLastVault(), isNull);
      await file.writeAsString('{"lastVault": 3}');
      expect(await settings.readLastVault(), isNull);
      await file.writeAsString('{"lastVault": ""}');
      expect(await settings.readLastVault(), isNull);
    });

    test('saves and reads back, keeping the pad feel', () async {
      const feel = PadFeel(hold: Duration(milliseconds: 120));
      await settings.writePadFeel(feel);
      await settings.writeLastVault('Work');

      expect(await settings.readLastVault(), 'Work');
      expect(await settings.readPadFeel(), feel);
    });

    test('saving both at once keeps both', () async {
      const feel = PadFeel(hold: Duration(milliseconds: 120));
      await Future.wait([
        settings.writePadFeel(feel),
        settings.writeLastVault('Work'),
      ]);

      expect(await settings.readLastVault(), 'Work');
      expect(await settings.readPadFeel(), feel);
    });
  });

  group('linked vaults', () {
    test('saves and reads back, skipping broken entries', () async {
      await settings.writeLastVault('linked:1');
      await settings.writeLinkedVaults(const [
        Vault(id: 'linked:1', name: 'Notes', bookmark: 'b1'),
        Vault(id: 'Personal', name: 'Personal'), // not linked: not saved
      ]);

      final linked = await settings.readLinkedVaults();
      expect(linked.map((v) => (v.id, v.name, v.bookmark)), [
        ('linked:1', 'Notes', 'b1'),
      ]);
      expect(await settings.readLastVault(), 'linked:1'); // kept

      await file.writeAsString(
        '{"linkedVaults": [{"id": "linked:2"}, 4, '
        '{"id": "linked:3", "name": "Work", "bookmark": "b3"}]}',
      );
      expect((await settings.readLinkedVaults()).map((v) => v.name), ['Work']);
    });
  });
}
