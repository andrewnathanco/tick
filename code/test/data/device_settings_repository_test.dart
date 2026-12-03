import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/models/pad_feel.dart';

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
}
