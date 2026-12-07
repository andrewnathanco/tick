import 'package:flutter/foundation.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/models/command_action.dart';

export 'package:tick/models/app_symbol.dart';
export 'package:tick/models/command_action.dart';

/// A command: a name, the chain of dots that triggers it, the symbol that
/// marks it on the pad, and what it does.
class Command {
  const Command({
    required this.id,
    required this.name,
    required this.chain,
    required this.symbol,
    this.action,
  });

  final String id;
  final String name;

  /// Cell indices in order, e.g. `[10, 7, 4]`.
  final List<int> chain;

  /// Shown on the dot that would complete the chain, once the chain is one
  /// dot away from it.
  final AppSymbol symbol;

  /// What it does when locked in. Null for a command saved before actions
  /// existed, or with an action this version doesn't know.
  final CommandAction? action;

  Command copyWith({
    String? name,
    List<int>? chain,
    AppSymbol? symbol,
    CommandAction? action,
  }) => Command(
    id: id,
    name: name ?? this.name,
    chain: chain ?? this.chain,
    symbol: symbol ?? this.symbol,
    action: action ?? this.action,
  );

  @override
  bool operator ==(Object other) =>
      other is Command &&
      other.id == id &&
      other.name == name &&
      listEquals(other.chain, chain) &&
      other.symbol == symbol &&
      other.action == action;

  @override
  int get hashCode =>
      Object.hash(id, name, Object.hashAll(chain), symbol, action);

  @override
  String toString() => 'Command($name, $chain)';
}
