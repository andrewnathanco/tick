import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_repository.dart';

/// Version 1: `.tick/settings.json` held the vault's list settings; they
/// move to `.tick/lists.json`, and `settings.json` keeps the version.
class SplitTickSettings extends VaultMigration {
  const SplitTickSettings();

  static const settingsPath = '.tick/settings.json';
  static const listsPath = '.tick/lists.json';

  /// The keys that move.
  static const _moving = ['defaultList', 'lists'];

  @override
  int get to => 1;

  @override
  Future<bool> needed(VaultRepository vault) async {
    final settings = await readTickJson(vault, settingsPath);
    return _moving.any(settings.containsKey);
  }

  @override
  Future<String> describe(VaultRepository vault) async =>
      'Tick\'s own settings, in the hidden .tick folder, are split into a '
      'file for each section.';

  @override
  Future<void> run(VaultRepository vault) async {
    final settings = await readTickJson(vault, settingsPath);
    final moving = {
      for (final key in _moving)
        if (settings.containsKey(key)) key: settings[key],
    };
    if (moving.isEmpty) return;

    // lists.json first: if this is cut off before settings.json is
    // rewritten, running it again copies the same keys over again
    final lists = await readTickJson(vault, listsPath)
      ..addAll(moving);
    await writeTickJson(vault, listsPath, lists);
    _moving.forEach(settings.remove);
    await writeTickJson(vault, settingsPath, settings);
  }
}
