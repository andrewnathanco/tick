import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/models/vault.dart';

void main() {
  late Directory folder;
  late DeviceSettingsRepository device;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('tick_app_cubit');
    device = DeviceSettingsRepository(File('${folder.path}/settings.json'));
  });
  tearDown(() => folder.delete(recursive: true));

  test('remembers each vault opened, for next launch', () async {
    final app = AppCubit(device: device);
    addTearDown(app.close);
    const work = Vault(id: 'Work', name: 'Work');

    await app.selectVault(work);

    expect(app.state.vault, work);
    expect(await device.readLastVault(), 'Work');
  });

  test('leaving a vault keeps it remembered', () async {
    final app = AppCubit(device: device);
    addTearDown(app.close);

    await app.selectVault(const Vault(id: 'Work', name: 'Work'));
    app.clearVault();

    expect(app.state.vault, isNull);
    expect(await device.readLastVault(), 'Work');
  });

  test('opens even if it can\'t be remembered', () async {
    // the settings "file" is a folder, so saving fails
    final broken = DeviceSettingsRepository(File(folder.path));
    final app = AppCubit(device: broken);
    addTearDown(app.close);

    await app.selectVault(const Vault(id: 'Work', name: 'Work'));
    expect(app.state.vault?.id, 'Work');
  });
}
