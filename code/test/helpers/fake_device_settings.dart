import 'dart:io';

import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/models/pad_feel.dart';

/// Device settings kept in memory, for widget tests (real files don't
/// finish on the test's simulated clock).
class FakeDeviceSettingsRepository extends DeviceSettingsRepository {
  FakeDeviceSettingsRepository([this.saved]) : super(File('unused'));

  PadFeel? saved;

  @override
  Future<PadFeel> readPadFeel() async => saved ?? const PadFeel();

  @override
  Future<void> writePadFeel(PadFeel feel) async => saved = feel;
}

DeviceSettingsCubit fakeDeviceSettings([PadFeel feel = const PadFeel()]) =>
    DeviceSettingsCubit(FakeDeviceSettingsRepository(), feel);
