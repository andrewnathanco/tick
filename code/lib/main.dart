import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tick/app/app.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/data/stores_repository.dart';

/// The store created on first launch.
const _defaultStoreName = 'Personal';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final documents = await getApplicationDocumentsDirectory();
  final stores = StoresRepository(Directory('${documents.path}/Stores'));

  // first launch: create a store; with only one store, open it straight away
  var all = await stores.list();
  if (all.isEmpty) all = [await stores.create(_defaultStoreName)];
  final initial = all.length == 1 ? all.single : null;

  runApp(
    RepositoryProvider.value(
      value: stores,
      child: BlocProvider(
        create: (_) => AppCubit(initial),
        child: const TickApp(),
      ),
    ),
  );
}
