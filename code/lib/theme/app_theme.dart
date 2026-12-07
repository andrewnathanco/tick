import 'package:material_ui/material_ui.dart';
import 'package:tick/theme/tick_palette.dart';

/// Tick's look: colors from a [TickPalette], and the text styles and shapes
/// that stay the same whatever the colors.
class AppTheme {
  static ThemeData light([TickPalette palette = const TickPalette()]) =>
      build(palette, Brightness.light);

  static ThemeData dark([TickPalette palette = const TickPalette()]) =>
      build(palette, Brightness.dark);

  static ThemeData build(TickPalette palette, Brightness brightness) {
    final scheme = palette.scheme(brightness);
    final base = ThemeData(colorScheme: scheme);

    return base.copyWith(
      // sheets (showAppSheet) take their colors from here, so an open sheet
      // follows a change of colors or of light and dark
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
      ),
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.4),
      ),
    );
  }
}
