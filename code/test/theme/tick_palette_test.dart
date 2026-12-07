import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/theme/tick_palette.dart';

void main() {
  const blue = Color(0xFF2196F3);
  const red = Color(0xFFF44336);

  test('works every color out from the seed', () {
    final scheme = const TickPalette(seed: blue).scheme(Brightness.light);
    expect(
      scheme,
      ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.light),
    );
  });

  test('a color set by hand replaces that role, in its mode only', () {
    final palette = const TickPalette().withRole(
      Brightness.dark,
      ColorRole.primary,
      red,
    );
    expect(palette.scheme(Brightness.dark).primary, red);
    expect(palette.scheme(Brightness.light).primary, isNot(red));
  });

  test('every role can be read and set', () {
    final base = const TickPalette().scheme(Brightness.light);
    for (final role in ColorRole.values) {
      expect(role.of(role.apply(base, red)), red, reason: role.name);
    }
  });

  test('a role set back to null is worked out again', () {
    final palette = const TickPalette()
        .withRole(Brightness.light, ColorRole.surface, red)
        .withRole(Brightness.light, ColorRole.surface, null);
    expect(palette, const TickPalette());
  });

  test('saves as JSON and reads it back', () {
    final palette = const TickPalette(seed: blue)
        .withRole(Brightness.light, ColorRole.primary, red)
        .withRole(
          Brightness.dark,
          ColorRole.onSurface,
          const Color(0xFFEEEEEE),
        );
    expect(palette.toJson(), {
      'seed': '#2196F3',
      'light': {'primary': '#F44336'},
      'dark': {'onSurface': '#EEEEEE'},
    });
    expect(TickPalette.fromJson(palette.toJson()), palette);
  });

  test('reads what it doesn\'t understand as the defaults', () {
    expect(TickPalette.fromJson(null), const TickPalette());
    expect(TickPalette.fromJson('blue'), const TickPalette());
    expect(
      TickPalette.fromJson({
        'seed': 'blue',
        'light': {'primary': '#12', 'nope': '#FFFFFF', 'surface': 3},
      }),
      const TickPalette(),
    );
  });

  test('reads hex with or without #, in any case', () {
    expect(TickPalette.parseHex('#2196f3'), blue);
    expect(TickPalette.parseHex(' 2196F3 '), blue);
    expect(TickPalette.parseHex('#2196F'), isNull);
    expect(TickPalette.parseHex('#FF2196F3'), isNull);
    expect(TickPalette.hex(blue), '#2196F3');
  });
}
