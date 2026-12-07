import 'dart:convert';

import 'package:tick/data/vault_repository.dart';
import 'package:tick/models/command.dart';

/// Reads and writes a vault's commands, kept in `.tick/commands.json`:
///
/// ```json
/// {
///   "commands": [
///     {
///       "id": "k3x9", "name": "Groceries", "chain": [10, 7], "emoji": "🛒",
///       "action": {"type": "openList", "list": "Tick/Lists/Groceries.md"}
///     },
///     {
///       "id": "k3xa", "name": "Idea", "chain": [11, 8], "icon": "idea",
///       "action": {"type": "addToList", "list": "Tick/Lists/Inbox.md"}
///     }
///   ]
/// }
/// ```
class CommandsRepository {
  CommandsRepository(this._vault);

  final VaultRepository _vault;

  static const path = '.tick/commands.json';

  /// The saved commands, in order. None if there's no file yet; a broken
  /// file or entry is skipped rather than stopping the vault opening.
  Future<List<Command>> read() async {
    if (!await _vault.exists(path)) return const [];
    final Object? json;
    try {
      json = jsonDecode(await _vault.read(path));
    } on FormatException {
      return const [];
    }
    final entries = json is Map ? json['commands'] : null;
    if (entries is! List) return const [];
    return [for (final entry in entries) ?_fromJson(entry)];
  }

  Future<void> write(List<Command> commands) => _vault.write(
    path,
    '${const JsonEncoder.withIndent('  ').convert({
      'commands': [for (final command in commands) _toJson(command)],
    })}\n',
  );

  static Map<String, Object?> _toJson(Command command) => {
    'id': command.id,
    'name': command.name,
    'chain': command.chain,
    ...switch (command.symbol) {
      EmojiSymbol(:final emoji) => {'emoji': emoji},
      IconSymbol(:final name) => {'icon': name},
    },
    if (command.action case final action?) 'action': _actionToJson(action),
  };

  static Map<String, Object?> _actionToJson(
    CommandAction action,
  ) => switch (action) {
    OpenListAction(:final listPath) => {'type': 'openList', 'list': listPath},
    AddToListAction(:final listPath) => {'type': 'addToList', 'list': listPath},
    SelectListAction(:final listPath) => {
      'type': 'selectList',
      'list': listPath,
    },
    CreateListAction() => {'type': 'createList'},
  };

  /// Null for a missing or unknown action, so the command still loads.
  static CommandAction? _actionFromJson(Object? json) {
    if (json is! Map) return null;
    final list = json['list'];
    return switch (json['type']) {
      'openList' when list is String => OpenListAction(list),
      'addToList' when list is String => AddToListAction(list),
      'selectList' when list is String => SelectListAction(list),
      'createList' => const CreateListAction(),
      _ => null,
    };
  }

  static Command? _fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    final chain = json['chain'];
    final emoji = json['emoji'];
    final icon = json['icon'];
    if (id is! String || name is! String || chain is! List) return null;
    if (chain.isEmpty || chain.any((cell) => cell is! int)) return null;

    final AppSymbol symbol;
    if (emoji is String) {
      symbol = EmojiSymbol(emoji);
    } else if (icon is String) {
      symbol = IconSymbol(icon);
    } else {
      return null;
    }
    return Command(
      id: id,
      name: name,
      chain: chain.cast<int>(),
      symbol: symbol,
      action: _actionFromJson(json['action']),
    );
  }
}
