import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/screens/settings/settings_sheet.dart';

void main() {
  testWidgets('picks the default list', (tester) async {
    // created inside the test, so saves run on its simulated clock
    final vault = InMemoryVaultRepository({'Lists/Groceries.md': ''});
    final settings = VaultSettingsCubit(VaultSettingsRepository(vault));
    addTearDown(settings.close);
    await settings.load();

    await tester.pumpWidget(
      RepositoryProvider.value(
        value: ListsRepository(vault),
        child: BlocProvider.value(
          value: settings,
          child: const MaterialApp(home: Scaffold(body: SettingsSheet())),
        ),
      ),
    );

    expect(find.text('Default list'), findsOneWidget);
    expect(find.text('Inbox'), findsOneWidget);

    await tester.tap(find.text('Default list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groceries'));
    await tester.pumpAndSettle();

    expect(settings.state?.defaultList.name, 'Groceries');
    expect(find.text('Groceries'), findsOneWidget); // shown on the tile
    expect(
      vault.files[VaultSettingsRepository.path],
      contains('Lists/Groceries.md'),
    );
  });
}
