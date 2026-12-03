import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/models/command.dart';

/// The open vault's commands.
class CommandsCubit extends Cubit<List<Command>> {
  CommandsCubit([List<Command>? commands]) : super(commands ?? sampleCommands);

  /// The command whose chain is exactly [chain], or null if there's none.
  Command? find(List<int> chain) {
    for (final command in state) {
      if (listEquals(command.chain, chain)) return command;
    }
    return null;
  }

  /// Commands whose chain starts with [chain], the exact match (if any)
  /// first, then the rest in their usual order.
  List<Command> startingWith(List<int> chain) {
    final exact = <Command>[];
    final longer = <Command>[];
    for (final command in state) {
      if (!_startsWith(command.chain, chain)) continue;
      (command.chain.length == chain.length ? exact : longer).add(command);
    }
    return [...exact, ...longer];
  }

  /// The dots that continue [chain] toward at least one command.
  Set<int> nextDots(List<int> chain) => {
    for (final command in state)
      if (command.chain.length > chain.length &&
          _startsWith(command.chain, chain))
        command.chain[chain.length],
  };

  /// The commands [chain] is one dot away from, by the dot that would
  /// complete each.
  Map<int, Command> completions(List<int> chain) => {
    for (final command in state)
      if (command.chain.length == chain.length + 1 &&
          _startsWith(command.chain, chain))
        command.chain.last: command,
  };

  static bool _startsWith(List<int> list, List<int> prefix) {
    if (prefix.length > list.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (list[i] != prefix[i]) return false;
    }
    return true;
  }
}

/// Hard-coded until commands are saved per vault. Chains assume the 5-row
/// grid, where 9, 10 and 11 are the dots just above the button.
const sampleCommands = [
  Command(
    id: 'up',
    name: 'Sample: up',
    chain: [10, 7],
    symbol: EmojiSymbol('📝'),
  ),
  Command(
    id: 'up-up',
    name: 'Sample: up up',
    chain: [10, 7, 4],
    symbol: EmojiSymbol('🚀'),
  ),
  Command(
    id: 'left-hook',
    name: 'Sample: left hook',
    chain: [10, 6],
    symbol: IconSymbol(Icons.shopping_cart_outlined),
  ),
  Command(
    id: 'right-side',
    name: 'Sample: right side',
    chain: [11, 8, 5],
    symbol: IconSymbol(Icons.timer_outlined),
  ),
];
