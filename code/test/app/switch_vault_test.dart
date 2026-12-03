import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/screens/home/home_screen.dart';
import 'package:tick/screens/settings/settings_sheet.dart';
import 'package:tick/screens/vault/select_vault.dart';

import '../helpers/fake_device_settings.dart';

void main() {
  late VaultsRepository vaults;

  /// Opens the app on a "Personal" vault in a temporary folder (real files,
  /// so the vault's settings load like in the app), then opens settings.
  Future<void> openSettings(WidgetTester tester) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('tick_switch_vault'),
    ))!;
    addTearDown(() => tester.runAsync(() => root.delete(recursive: true)));
    vaults = VaultsRepository(root);
    final vault = (await tester.runAsync(() => vaults.create('Personal')))!;

    await tester.pumpWidget(
      RepositoryProvider.value(
        value: vaults,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => fakeDeviceSettings()),
            BlocProvider(create: (_) => AppCubit(vault)),
          ],
          child: const TickApp(),
        ),
      ),
    );
    await _letFilesLoad(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    showSettingsSheet(
      tester.element(find.byType(HomeScreen)),
      list: ListRef.inbox,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('App')); // vault settings are app-wide
    await tester.pumpAndSettle();
  }

  testWidgets('switching vault from settings goes back to the picker', (
    tester,
  ) async {
    await openSettings(tester);
    await tester.tap(find.text('Switch vault'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // the sheet closing

    expect(find.byType(VaultScreen), findsOneWidget);
    expect(find.text('Switch vault'), findsNothing);
  });

  testWidgets('deleting the vault from settings goes back to the picker', (
    tester,
  ) async {
    await openSettings(tester);
    await tester.ensureVisible(find.text('Delete vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete vault'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Personal');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete vault'));
    await tester.pump();
    await _letFilesLoad(tester);
    await tester.pump(const Duration(seconds: 1)); // the sheets closing

    expect(find.byType(VaultScreen), findsOneWidget);
    expect(await tester.runAsync(vaults.list), isEmpty);
  });
}

/// Real file reads finish outside the test's simulated clock.
Future<void> _letFilesLoad(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}
