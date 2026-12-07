import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/palette_cubit.dart';
import 'package:tick/data/app_settings_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/screens/settings/app_settings/colors_sheet.dart';
import 'package:tick/theme/tick_palette.dart';

void main() {
  late InMemoryVaultRepository vault;
  late PaletteCubit palette;

  Future<void> openSheet(
    WidgetTester tester, {
    TickPalette start = const TickPalette(),
    ThemeMode mode = ThemeMode.light,
  }) async {
    vault = InMemoryVaultRepository();
    palette = PaletteCubit(AppSettingsRepository(vault));
    addTearDown(palette.close);
    await palette.setPalette(start);

    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider.value(
        value: palette,
        child: MaterialApp(
          theme: ThemeData(brightness: Brightness.light),
          darkTheme: ThemeData(brightness: Brightness.dark),
          themeMode: mode,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showColorsSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('picking an accent applies and saves it', (tester) async {
    await openSheet(tester);
    await tester.tap(find.bySemanticsLabel('#009688')); // teal
    await tester.pumpAndSettle();

    expect(palette.state.seed, const Color(0xFF009688));
    expect(
      vault.files[AppSettingsRepository.path],
      contains('"seed": "#009688"'),
    );
  });

  testWidgets('lists the colors for the mode showing', (tester) async {
    await openSheet(tester, mode: ThemeMode.dark);
    expect(find.text('Colors in dark mode'), findsOneWidget);
    expect(find.text('Primary'), findsOneWidget);
    expect(find.text('Background'), findsOneWidget);
  });

  testWidgets('sets one color by hex, in that mode only', (tester) async {
    await openSheet(tester);
    await tester.tap(find.text('Primary'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Hex'), '#3d5afe');
    await tester.pump();
    await tester.tap(find.text('Use this color'));
    await tester.pumpAndSettle();

    expect(palette.state.light, {ColorRole.primary: const Color(0xFF3D5AFE)});
    expect(palette.state.dark, isEmpty);
    expect(find.text('Custom'), findsOneWidget);
  });

  testWidgets('won\'t use a color that isn\'t #RRGGBB', (tester) async {
    await openSheet(tester);
    await tester.tap(find.text('Primary'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Hex'), '#3d5');
    await tester.pump();

    expect(find.text('Use #RRGGBB, like #3D5AFE'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Use this color'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('a color set by hand can go back to the accent\'s', (
    tester,
  ) async {
    await openSheet(
      tester,
      start: const TickPalette(light: {ColorRole.primary: Color(0xFF000000)}),
    );
    await tester.tap(find.text('Primary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Work it out from the accent'));
    await tester.pumpAndSettle();

    expect(palette.state, const TickPalette());
  });

  testWidgets('goes back to Tick\'s colors', (tester) async {
    await openSheet(tester, start: const TickPalette(seed: Color(0xFF009688)));
    await tester.tap(find.text('Back to Tick\'s colors'));
    await tester.pumpAndSettle();

    expect(palette.state, const TickPalette());
    expect(vault.files[AppSettingsRepository.path], isNot(contains('theme')));
    expect(find.text('Back to Tick\'s colors'), findsNothing);
  });
}
