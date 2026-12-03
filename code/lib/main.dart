import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tick/app/app.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/data/vaults_repository.dart';

/// The vault created on first launch.
const _defaultVaultName = 'Personal';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // this device's settings live in the app's own folder, outside the vaults
  final support = await getApplicationSupportDirectory();
  final deviceSettings = DeviceSettingsRepository(
    File('${support.path}/settings.json'),
  );
  final device = DeviceSettingsCubit(deviceSettings);
  await device.load();

  final documents = await getApplicationDocumentsDirectory();
  final vaults = VaultsRepository(Directory('${documents.path}/Vaults'));

  // first launch: create a vault. After that, open the vault used last
  // time, or the only one; with several and none remembered, ask.
  var all = await vaults.list();
  if (all.isEmpty) all = [await vaults.create(_defaultVaultName)];
  final initial = pickStartVault(all, await _lastVault(deviceSettings));

  runApp(
    RepositoryProvider.value(
      value: vaults,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: device),
          BlocProvider(
            create: (_) => AppCubit(vault: initial, device: deviceSettings),
          ),
        ],
        child: const TickApp(),
      ),
    ),
  );
}

Future<String?> _lastVault(DeviceSettingsRepository settings) async {
  try {
    return await settings.readLastVault();
  } catch (_) {
    return null; // unreadable: as if none was remembered
  }
}
