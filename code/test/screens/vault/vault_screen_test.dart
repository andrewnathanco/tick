import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/data/device_settings_repository.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/models/vault.dart';
import 'package:tick/screens/vault/select_vault.dart';

import '../../helpers/fake_folder_access.dart';

void main() {
  late FakeFolderAccess folders;
  late DeviceSettingsRepository device;
  late AppCubit app;

  /// The vault picker, on a "Personal" vault plus any [linked] ones, with
  /// folder linking unless [canLink] is false.
  Future<void> showPicker(
    WidgetTester tester, {
    bool canLink = true,
    List<Vault> linked = const [],
  }) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('tick_vault_screen'),
    ))!;
    addTearDown(() => tester.runAsync(() => root.delete(recursive: true)));
    folders = FakeFolderAccess();
    device = DeviceSettingsRepository(File('${root.path}/settings.json'));
    final vaults = VaultsRepository(
      Directory('${root.path}/Vaults'),
      folders: canLink ? folders : null,
      device: device,
    );
    await tester.runAsync(() async {
      await vaults.create('Personal');
      await device.writeLinkedVaults(linked);
    });
    app = AppCubit(device: device);
    addTearDown(app.close);

    await tester.pumpWidget(
      RepositoryProvider.value(
        value: vaults,
        child: BlocProvider.value(
          value: app,
          child: const MaterialApp(home: VaultScreen()),
        ),
      ),
    );
    await _letFilesLoad(tester);
  }

  testWidgets('offers to open a folder where it can', (tester) async {
    await showPicker(tester);
    expect(find.text('Open Folder'), findsOneWidget);
  });

  testWidgets('doesn\'t offer it where it can\'t', (tester) async {
    await showPicker(tester, canLink: false);
    expect(find.text('Personal'), findsOneWidget);
    expect(find.text('Open Folder'), findsNothing);
  });

  testWidgets('opens a picked folder as a vault, and remembers it', (
    tester,
  ) async {
    await showPicker(tester);
    folders.nextPick = (name: 'Notes', bookmark: 'b');

    await tester.tap(find.text('Open Folder'));
    await _letFilesLoad(tester, until: () => app.state.vault != null);

    expect(app.state.vault?.name, 'Notes');
    expect(app.state.vault?.isLinked, isTrue);
    final linked = (await tester.runAsync(device.readLinkedVaults))!;
    expect(linked.single.name, 'Notes');
  });

  testWidgets('a folder that can\'t be reached says so, and can be removed', (
    tester,
  ) async {
    await showPicker(
      tester,
      linked: const [Vault(id: 'linked:1', name: 'Notes', bookmark: 'gone')],
    );
    folders.unavailable.add('gone');
    expect(find.text('Linked folder'), findsOneWidget);

    await tester.tap(find.text('Notes'));
    await _letFilesLoad(
      tester,
      until: () => find.textContaining('Can\'t open').evaluate().isNotEmpty,
    );

    expect(app.state.vault, isNull); // not opened
    expect(find.textContaining('Can\'t open "Notes"'), findsOneWidget);

    await tester.pumpAndSettle(); // the message slides in
    await tester.tap(find.text('Remove'));
    await _letFilesLoad(
      tester,
      until: () => find.text('Notes').evaluate().isEmpty,
    );

    expect(find.text('Notes'), findsNothing);
    expect(find.text('Personal'), findsOneWidget);
    expect((await tester.runAsync(device.readLinkedVaults))!, isEmpty);
  });
}

/// Real file reads finish outside the test's simulated clock: gives them
/// time, until [until] holds (or a few seconds pass).
Future<void> _letFilesLoad(
  WidgetTester tester, {
  bool Function()? until,
}) async {
  for (var i = 0; i < 150; i++) {
    if (i >= 20 && (until?.call() ?? true)) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}
