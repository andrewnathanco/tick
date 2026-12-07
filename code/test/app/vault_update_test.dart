import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tick/app/app.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_repository.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/screens/home/home_screen.dart';
import 'package:tick/screens/vault/select_vault.dart';
import 'package:tick/screens/vault/vault_update_screen.dart';

import '../helpers/fake_device_settings.dart';

void main() {
  late VaultRepository files;

  /// Opens the app on a "Personal" vault whose `.tick/settings.json` is
  /// [settings] (real files, as in the app).
  Future<void> openVault(WidgetTester tester, String settings) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('tick_vault_update'),
    ))!;
    addTearDown(() => tester.runAsync(() => root.delete(recursive: true)));
    final vaults = VaultsRepository(root);
    final vault = (await tester.runAsync(() => vaults.create('Personal')))!;
    files = vaults.filesOf(vault);
    await tester.runAsync(() async {
      await files.write('Lists/Groceries.md', '- [ ] eggs\n');
      await files.delete('Tick/Lists/Inbox.md'); // as before version 2
      await files.write('Inbox.md', '');
      await files.write(VaultLayout.path, settings);
    });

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
  }

  const old = '{"defaultList": "Lists/Groceries.md"}';

  testWidgets('an up-to-date vault opens straight away', (tester) async {
    await openVault(tester, '{"version": 2}');
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('asks before updating an out-of-date vault', (tester) async {
    await openVault(tester, old);

    expect(find.text('"Personal" is out of date'), findsOneWidget);
    expect(
      find.text(
        'Inbox.md and the list in Lists/ (Groceries) move into Tick/Lists.',
      ),
      findsOneWidget,
    );
    expect(find.byType(HomeScreen), findsNothing);
    expect(
      await tester.runAsync(() => files.read(VaultLayout.path)),
      old, // untouched until agreed
    );
  });

  testWidgets('updating opens the vault, with its settings moved', (
    tester,
  ) async {
    await openVault(tester, old);
    await tester.tap(find.text('Update vault'));
    await _letFilesLoad(tester, until: find.text('eggs'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('eggs'), findsOneWidget); // opened on its default list
    expect(
      await tester.runAsync(() => files.read('.tick/lists.json')),
      contains('"defaultList": "Tick/Lists/Groceries.md"'),
    );
    expect(await tester.runAsync(() => files.exists('Inbox.md')), isFalse);
  });

  testWidgets('choosing another vault goes back to the picker', (tester) async {
    await openVault(tester, old);
    await tester.tap(find.text('Choose another vault'));
    await _letFilesLoad(tester);

    expect(find.byType(VaultScreen), findsOneWidget);
  });

  testWidgets('a vault from a newer Tick can\'t open', (tester) async {
    await openVault(tester, '{"version": 99}');

    expect(find.text('"Personal" needs a newer Tick'), findsOneWidget);
    expect(find.text('Update vault'), findsNothing);
    expect(find.byType(VaultUpdateScreen), findsOneWidget);
  });
}

/// Real file reads finish outside the test's simulated clock. Each step
/// lets the next few run; an upgrade then a load takes a good many, so it
/// can wait [until] something shows.
Future<void> _letFilesLoad(WidgetTester tester, {Finder? until}) async {
  for (var i = 0; i < 300; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
    if (until == null ? i >= 40 : until.evaluate().isNotEmpty) return;
  }
}
