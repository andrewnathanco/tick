import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tick/app/app.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/app/theme_mode_cubit.dart';
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/data/folder_access.dart';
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
  final themeMode = ThemeModeCubit(deviceSettings);
  await Future.wait([device.load(), themeMode.load()]);

  final documents = await getApplicationDocumentsDirectory();
  final vaults = VaultsRepository(
    Directory('${documents.path}/Vaults'),
    // folders elsewhere (such as an Obsidian vault) can be opened on iOS
    folders: Platform.isIOS ? const ChannelFolderAccess() : null,
    device: deviceSettings,
  );

  // first launch: create a vault. After that, open the vault used last
  // time, or the only one; with several and none remembered, ask.
  var all = await vaults.list();
  if (all.isEmpty) all = [await vaults.create(_defaultVaultName)];
  var initial = pickStartVault(all, await _lastVault(deviceSettings));
  // a linked folder may have moved or lost access: ask instead
  if (initial != null && !await vaults.isAvailable(initial)) initial = null;

  runApp(
    RepositoryProvider.value(
      value: vaults,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: device),
          BlocProvider.value(value: themeMode),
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
