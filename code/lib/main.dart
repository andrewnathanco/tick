import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tick/app/app.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/data/vaults_repository.dart';

/// The vault created on first launch.
const _defaultVaultName = 'Personal';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final documents = await getApplicationDocumentsDirectory();
  final vaults = VaultsRepository(Directory('${documents.path}/Vaults'));

  // first launch: create a vault; with only one vault, open it straight away
  var all = await vaults.list();
  if (all.isEmpty) all = [await vaults.create(_defaultVaultName)];
  final initial = all.length == 1 ? all.single : null;

  runApp(
    RepositoryProvider.value(
      value: vaults,
      child: BlocProvider(
        create: (_) => AppCubit(initial),
        child: const TickApp(),
      ),
    ),
  );
}
