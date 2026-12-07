import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/theme/app_theme.dart';

void main() {
  testWidgets('an open sheet follows a change between light and dark', (
    tester,
  ) async {
    final mode = ValueNotifier(ThemeMode.dark);
    addTearDown(mode.dispose);

    await tester.pumpWidget(
      ValueListenableBuilder(
        valueListenable: mode,
        builder: (context, mode, _) => MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAppSheet(
                  context,
                  title: 'Sheet',
                  child: const Text('x'),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    Color sheetColor() => tester
        .widget<Material>(
          find
              .descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(Material),
              )
              .first,
        )
        .color!;

    expect(sheetColor(), AppTheme.dark().colorScheme.surfaceContainerLow);

    mode.value = ThemeMode.light;
    await tester.pumpAndSettle();
    expect(sheetColor(), AppTheme.light().colorScheme.surfaceContainerLow);
  });
}
