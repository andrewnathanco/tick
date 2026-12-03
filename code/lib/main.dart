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
  final device = DeviceSettingsCubit(
    DeviceSettingsRepository(File('${support.path}/settings.json')),
  );
  await device.load();

  final documents = await getApplicationDocumentsDirectory();
  final vaults = VaultsRepository(Directory('${documents.path}/Vaults'));

  // first launch: create a vault; with only one vault, open it straight away
  var all = await vaults.list();
  if (all.isEmpty) all = [await vaults.create(_defaultVaultName)];
  final initial = all.length == 1 ? all.single : null;

  runApp(
    RepositoryProvider.value(
      value: vaults,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: device),
          BlocProvider(create: (_) => AppCubit(initial)),
        ],
        child: const TickApp(),
      ),
    ),
  );
}
