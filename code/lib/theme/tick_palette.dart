import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The colors Tick's screens use, by role. Every color on screen comes from
/// one of these (through `Theme.of(context).colorScheme`), never a fixed
/// color, so a palette can change them all.
///
/// They're Material's color roles. Only the ones Tick uses are listed, so
/// those are the ones a palette can set. Add a role here before using it
/// in a screen.
enum ColorRole {
  primary('Primary', 'Buttons, switches, selected things, icons'),
  onPrimary('On primary', 'Text and icons on primary'),
  primaryContainer('Primary container', 'Selected symbols, soft highlights'),
  onPrimaryContainer('On primary container', 'Text on primary container'),
  surface('Background', 'Screens and sheets'),
  onSurface('Text', 'Text and icons'),
  onSurfaceVariant('Secondary text', 'Hints, captions, quieter icons'),
  surfaceContainerLow('Low container', 'Sheets'),
  surfaceContainer('Container', 'Grouped settings'),
  surfaceContainerHighest('High container', 'Pad dots, fields'),
  outline('Outline', 'Borders and dividers'),
  error('Error', 'Errors and deleting'),
  onError('On error', 'Text on error');

  const ColorRole(this.label, this.usedFor);

  /// What it's called in settings.
  final String label;

  /// Where it shows, for settings.
  final String usedFor;

  /// [scheme]'s color for this role.
  Color of(ColorScheme scheme) => switch (this) {
    primary => scheme.primary,
    onPrimary => scheme.onPrimary,
    primaryContainer => scheme.primaryContainer,
    onPrimaryContainer => scheme.onPrimaryContainer,
    surface => scheme.surface,
    onSurface => scheme.onSurface,
    onSurfaceVariant => scheme.onSurfaceVariant,
    surfaceContainerLow => scheme.surfaceContainerLow,
    surfaceContainer => scheme.surfaceContainer,
    surfaceContainerHighest => scheme.surfaceContainerHighest,
    outline => scheme.outline,
    error => scheme.error,
    onError => scheme.onError,
  };

  /// [scheme] with this role set to [color].
  ColorScheme apply(ColorScheme scheme, Color color) => switch (this) {
    primary => scheme.copyWith(primary: color),
    onPrimary => scheme.copyWith(onPrimary: color),
    primaryContainer => scheme.copyWith(primaryContainer: color),
    onPrimaryContainer => scheme.copyWith(onPrimaryContainer: color),
    surface => scheme.copyWith(surface: color),
    onSurface => scheme.copyWith(onSurface: color),
    onSurfaceVariant => scheme.copyWith(onSurfaceVariant: color),
    surfaceContainerLow => scheme.copyWith(surfaceContainerLow: color),
    surfaceContainer => scheme.copyWith(surfaceContainer: color),
    surfaceContainerHighest => scheme.copyWith(surfaceContainerHighest: color),
    outline => scheme.copyWith(outline: color),
    error => scheme.copyWith(error: color),
    onError => scheme.copyWith(onError: color),
  };
}

/// A set of colors for Tick: a [seed] that every role is worked out from,
/// in light and dark, and any roles set by hand on top, for each.
///
/// Saved as JSON (see [toJson]), so a palette can later be a theme of its
/// own, shared or picked from several.
@immutable
class TickPalette {
  const TickPalette({
    this.seed = defaultSeed,
    this.light = const {},
    this.dark = const {},
  });

  static const defaultSeed = Color(0xFF673AB7); // deep purple

  /// The color the rest are worked out from (Material's color system).
  final Color seed;

  /// Roles set by hand in light mode, over those worked out from [seed].
  final Map<ColorRole, Color> light;

  /// Roles set by hand in dark mode.
  final Map<ColorRole, Color> dark;

  /// The roles set by hand for [brightness].
  Map<ColorRole, Color> setFor(Brightness brightness) =>
      brightness == Brightness.light ? light : dark;

  /// Every role's color for [brightness].
  ColorScheme scheme(Brightness brightness) {
    var scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    for (final MapEntry(key: role, value: color) in setFor(
      brightness,
    ).entries) {
      scheme = role.apply(scheme, color);
    }
    return scheme;
  }

  TickPalette withSeed(Color seed) =>
      TickPalette(seed: seed, light: light, dark: dark);

  /// With [role] set to [color] for [brightness], or back to the one worked
  /// out from the seed if [color] is null.
  TickPalette withRole(Brightness brightness, ColorRole role, Color? color) {
    final roles = {...setFor(brightness)};
    color == null ? roles.remove(role) : roles[role] = color;
    return brightness == Brightness.light
        ? TickPalette(seed: seed, light: roles, dark: dark)
        : TickPalette(seed: seed, light: light, dark: roles);
  }

  /// `{"seed": "#673AB7", "light": {"primary": "#…"}, "dark": {}}`. Roles
  /// not set are left out.
  Map<String, Object?> toJson() => {
    'seed': hex(seed),
    if (light.isNotEmpty) 'light': _rolesToJson(light),
    if (dark.isNotEmpty) 'dark': _rolesToJson(dark),
  };

  /// Reads [toJson]'s form. Anything missing or not understood (an unknown
  /// role, a color that isn't `#RRGGBB`) is left at its default.
  factory TickPalette.fromJson(Object? json) {
    if (json is! Map) return const TickPalette();
    return TickPalette(
      seed: parseHex(json['seed']) ?? defaultSeed,
      light: _rolesFromJson(json['light']),
      dark: _rolesFromJson(json['dark']),
    );
  }

  static Map<String, String> _rolesToJson(Map<ColorRole, Color> roles) => {
    for (final MapEntry(key: role, value: color) in roles.entries)
      role.name: hex(color),
  };

  static Map<ColorRole, Color> _rolesFromJson(Object? json) {
    if (json is! Map) return const {};
    return {
      for (final role in ColorRole.values) role: ?parseHex(json[role.name]),
    };
  }

  /// `#RRGGBB`, upper case.
  static String hex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// A color from `#RRGGBB` or `RRGGBB` (any case), or null.
  static Color? parseHex(Object? value) {
    if (value is! String) return null;
    final match = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(value.trim());
    if (match == null) return null;
    return Color(0xFF000000 | int.parse(match[1]!, radix: 16));
  }

  @override
  bool operator ==(Object other) =>
      other is TickPalette &&
      other.seed == seed &&
      mapEquals(other.light, light) &&
      mapEquals(other.dark, dark);

  @override
  int get hashCode => Object.hash(seed, light.length, dark.length);

  @override
  String toString() => 'TickPalette(${toJson()})';
}
