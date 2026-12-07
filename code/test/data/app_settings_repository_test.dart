import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/data/app_settings_repository.dart';
import 'package:tick/data/in_memory_vault_repository.dart';
import 'package:tick/theme/tick_palette.dart';

void main() {
  const path = AppSettingsRepository.path;
  late InMemoryVaultRepository vault;
  late AppSettingsRepository settings;

  void given(Map<String, String> files) {
    vault = InMemoryVaultRepository(files);
    settings = AppSettingsRepository(vault);
  }

  setUp(() => given({}));

  test('the default palette without a file', () async {
    expect(await settings.readPalette(), const TickPalette());
  });

  test('saves the palette and reads it back, keeping other keys', () async {
    given({path: '{"other": 1}'});
    const palette = TickPalette(seed: Color(0xFF2196F3));
    await settings.writePalette(palette);
    expect(await settings.readPalette(), palette);
    expect(vault.files[path], contains('"other": 1'));
    expect(vault.files[path], contains('"seed": "#2196F3"'));
  });

  test('the default palette takes the colors out of the file', () async {
    given({path: '{"theme": {"seed": "#2196F3"}, "other": 1}'});
    await settings.writePalette(const TickPalette());
    expect(vault.files[path], isNot(contains('theme')));
    expect(vault.files[path], contains('"other": 1'));
  });
}
