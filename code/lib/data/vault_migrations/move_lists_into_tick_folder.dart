import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_repository.dart';

/// Version 2: lists move into `Tick/Lists/`. The Inbox was `Inbox.md` at
/// the top of the vault and the others were in `Lists/`; now they're all
/// in one folder, which says whose they are.
///
/// List paths saved in `.tick/commands.json` (actions' lists) and
/// `.tick/lists.json` (the default list, each list's settings) follow
/// them.
///
/// A list that would land on a file already there with something else in
/// it is moved under a free name instead ("Groceries 2.md"), so nothing is
/// overwritten. Files in `Lists/` that aren't markdown stay where they
/// are.
class MoveListsIntoTickFolder extends VaultMigration {
  const MoveListsIntoTickFolder();

  static const oldInbox = 'Inbox.md';
  static const oldFolder = 'Lists';
  static const newFolder = 'Tick/Lists';

  static const _commandsPath = '.tick/commands.json';
  static const _listsPath = '.tick/lists.json';

  @override
  int get to => 2;

  @override
  Future<bool> needed(VaultRepository vault) async =>
      (await _toMove(vault)).isNotEmpty || await _hasOldPaths(vault);

  @override
  Future<String> describe(VaultRepository vault) async {
    final moving = await _toMove(vault);
    final lists = [
      for (final path in moving)
        if (path != oldInbox) _nameOf(path),
    ];
    final what = [
      if (moving.contains(oldInbox)) oldInbox,
      if (lists.isNotEmpty) _describeLists(lists),
    ];
    if (what.isEmpty) {
      return 'Commands and settings are updated for lists kept in '
          '$newFolder.';
    }
    return '${what.join(' and ')} move into $newFolder.';
  }

  static String _describeLists(List<String> names) {
    const shown = 3;
    final named = names.length <= shown
        ? names.join(', ')
        : '${names.take(shown).join(', ')} and ${names.length - shown} more';
    final count = names.length == 1 ? 'the list' : 'the ${names.length} lists';
    return '$count in $oldFolder/ ($named)';
  }

  @override
  Future<void> run(VaultRepository vault) async {
    for (final from in await _toMove(vault)) {
      final contents = await vault.read(from);
      final to = await _target(vault, from, contents);
      if (!await vault.exists(to)) await vault.write(to, contents);
      // before the old file goes, so a run cut off here still knows
      // where it went
      await _rewritePaths(vault, (path) => path == from ? to : null);
      await vault.delete(from);
    }
    // anything still pointing at the old places: lists that were never
    // saved (an Inbox with nothing in it yet) or were deleted
    await _rewritePaths(vault, _newPathOf);
  }

  /// The lists still in the old places, the Inbox first.
  static Future<List<String>> _toMove(VaultRepository vault) async => [
    if (await vault.exists(oldInbox)) oldInbox,
    for (final path in await vault.list(oldFolder))
      if (path.toLowerCase().endsWith('.md')) path,
  ];

  /// Where [from] goes: its name in [newFolder], or the first of "Name 2",
  /// "Name 3"… that's free or already holds the same [contents] (moved by
  /// an earlier run that was cut off).
  static Future<String> _target(
    VaultRepository vault,
    String from,
    String contents,
  ) async {
    final name = _nameOf(from);
    for (var n = 1; ; n++) {
      final path = '$newFolder/${n == 1 ? name : '$name $n'}.md';
      if (!await vault.exists(path)) return path;
      if (await vault.read(path) == contents) return path;
    }
  }

  /// [path]'s place in [newFolder], if it's in one of the old places.
  static String? _newPathOf(String path) {
    if (path == oldInbox) return '$newFolder/$oldInbox';
    if (path.startsWith('$oldFolder/') &&
        !path.contains('/', oldFolder.length + 1)) {
      return '$newFolder/${path.substring(oldFolder.length + 1)}';
    }
    return null;
  }

  static Future<bool> _hasOldPaths(VaultRepository vault) async {
    var found = false;
    await _forEachPath(vault, (path) {
      if (_newPathOf(path) != null) found = true;
      return null;
    }, write: false);
    return found;
  }

  /// Replaces each list path in the `.tick` files that [rename] gives a
  /// new one for.
  static Future<void> _rewritePaths(
    VaultRepository vault,
    String? Function(String path) rename,
  ) => _forEachPath(vault, rename, write: true);

  /// Calls [visit] with every list path saved in `.tick/commands.json` and
  /// `.tick/lists.json`, and if [write], saves the paths it returns in
  /// their place. Files with nothing changed aren't written.
  static Future<void> _forEachPath(
    VaultRepository vault,
    String? Function(String path) visit, {
    required bool write,
  }) async {
    // {"commands": [{"action": {"list": path}}]}
    final commands = await readTickJson(vault, _commandsPath);
    var commandsChanged = false;
    if (commands['commands'] case final List<Object?> entries) {
      for (final entry in entries) {
        if (entry case {'action': final Map<String, Object?> action}) {
          if (action['list'] case final String path) {
            if (visit(path) case final renamed?) {
              action['list'] = renamed;
              commandsChanged = true;
            }
          }
        }
      }
    }
    if (write && commandsChanged) {
      await writeTickJson(vault, _commandsPath, commands);
    }

    // {"defaultList": path, "lists": {path: {…}}}
    final lists = await readTickJson(vault, _listsPath);
    var listsChanged = false;
    if (lists['defaultList'] case final String path) {
      if (visit(path) case final renamed?) {
        lists['defaultList'] = renamed;
        listsChanged = true;
      }
    }
    if (lists['lists'] case final Map<String, Object?> each) {
      final renamedKeys = <String, Object?>{};
      for (final MapEntry(:key, :value) in each.entries) {
        final renamed = visit(key);
        if (renamed != null) listsChanged = true;
        renamedKeys[renamed ?? key] = value;
      }
      lists['lists'] = renamedKeys;
    }
    if (write && listsChanged) await writeTickJson(vault, _listsPath, lists);
  }

  static String _nameOf(String path) {
    final file = path.split('/').last;
    return file.substring(0, file.length - '.md'.length);
  }
}
