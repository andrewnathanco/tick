import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/palette_cubit.dart';
import 'package:tick/theme/tick_palette.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/home_screen.dart';
import 'package:tick/screens/settings/settings_sheet.dart';
import 'package:tick/screens/vault/select_vault.dart';

import '../helpers/fake_device_settings.dart';

void main() {
  late VaultsRepository vaults;

  /// Opens the app on a "Personal" vault in a temporary folder (real files,
  /// so the vault's settings load like in the app).
  Future<void> openHome(WidgetTester tester) async {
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
            BlocProvider(create: (_) => fakeThemeMode()),
            BlocProvider(create: (_) => AppCubit(vault: vault)),
          ],
          child: const TickApp(),
        ),
      ),
    );
    await _letFilesLoad(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
  }

  /// [openHome], then opens settings on the App tab.
  Future<void> openSettings(WidgetTester tester) async {
    await openHome(tester);
    showSettingsSheet(
      tester.element(find.byType(HomeScreen)),
      list: ListRef.inbox,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('App')); // vault settings are app-wide
    await tester.pumpAndSettle();
  }

  testWidgets('the vault\'s colors apply to every screen', (tester) async {
    await openHome(tester);
    final home = tester.element(find.byType(HomeScreen));
    await tester.runAsync(
      () => home.read<PaletteCubit>().setPalette(
        const TickPalette(light: {ColorRole.primary: Color(0xFF123456)}),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byType(HomeScreen))).colorScheme.primary,
      const Color(0xFF123456),
    );
  });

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

  testWidgets('coming back to the app reloads the vault\'s commands', (
    tester,
  ) async {
    await openHome(tester);
    final home = tester.element(find.byType(HomeScreen));
    expect(home.read<CommandsCubit>().state, isEmpty);

    // another device adds a command
    final vault = (await tester.runAsync(vaults.list))!.single;
    await tester.runAsync(
      () => CommandsRepository(vaults.filesOf(vault)).write(const [
        Command(
          id: 'x',
          name: 'From the iPad',
          chain: [10],
          symbol: EmojiSymbol('📱'),
          action: OpenListAction('Tick/Lists/Inbox.md'),
        ),
      ]),
    );
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await _letFilesLoad(tester);

    expect(home.read<CommandsCubit>().state.single.name, 'From the iPad');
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
