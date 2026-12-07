import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/widgets/pad_layer.dart';

/// The open vault's commands: loads them, and saves every change. Also
/// what each layer of the pad offers after a command picks a target.
class CommandsCubit extends Cubit<List<Command>> {
  CommandsCubit(this._commands, [super.initial = const []]);

  final CommandsRepository _commands;

  /// Where each target action sits, the same for every target of its kind.
  /// Not saved yet: every vault uses the defaults.
  final ActionLayout layout = const ActionLayout();

  /// The choices in the layer after [path] (see [PadLayers]): the actions
  /// for what the chain's command picks. Null if it picks nothing, or
  /// [path] is already a layer deep (deeper layers are planned).
  Map<int, PadChoice>? layerAfter(PadPath path) {
    if (path.picks.isNotEmpty) return null;
    final target = find(path.chain)?.action?.target;
    if (target == null) return null;
    return {
      for (final MapEntry(key: dot, value: action)
          in layout.forKind(target.kind).entries)
        dot: (icon: action.icon, label: action.label),
    };
  }

  /// What [path] runs: the chain's command's action, or for a picked
  /// target, the action picked on it. Null if the chain has no command, or
  /// nothing is on the dot picked.
  CommandAction? actionFor(PadPath path) {
    final action = find(path.chain)?.action;
    if (path.picks.isEmpty) return action;
    final target = action?.target;
    if (target == null || path.picks.length > 1) return null;
    return layout.forKind(target.kind)[path.picks.single]?.on(target);
  }

  Future<void> load() async {
    try {
      emit(await _commands.read());
    } catch (_) {
      // unreadable: carry on with none rather than block the pad
    }
  }

  /// Why [chain] can't be used, or null if it can. [editing] is the command
  /// being changed, which may keep its own chain.
  String? chainProblem(List<int> chain, {Command? editing}) {
    if (chain.isEmpty) return 'Draw a chain';
    final taken = find(chain);
    if (taken != null && taken.id != editing?.id) {
      return 'Already used by "${taken.name}"';
    }
    return null;
  }

  static String? nameProblem(String name) =>
      name.trim().isEmpty ? 'Enter a name' : null;

  static String? actionProblem(CommandAction? action) =>
      action == null ? 'Choose an action' : null;

  /// Adds and saves a command. Throws [ArgumentError] if the name, chain
  /// or action has a problem.
  Future<Command> create({
    required String name,
    required List<int> chain,
    required AppSymbol symbol,
    required CommandAction? action,
  }) async {
    final command = Command(
      id: DateTime.now().microsecondsSinceEpoch.toRadixString(36),
      name: name.trim(),
      chain: List.unmodifiable(chain),
      symbol: symbol,
      action: action,
    );
    _check(command);
    await _save([...state, command]);
    return command;
  }

  /// Replaces the command with [command]'s id, and saves. Throws
  /// [ArgumentError] if the name, chain or action has a problem.
  Future<void> update(Command command) async {
    _check(command, editing: command);
    await _save([
      for (final existing in state)
        existing.id == command.id ? command : existing,
    ]);
  }

  /// Deletes [command] and saves. Returns where it was, for [restore].
  Future<int> delete(Command command) async {
    final index = state.indexWhere((existing) => existing.id == command.id);
    if (index == -1) return -1;
    await _save([...state]..removeAt(index));
    return index;
  }

  /// Puts back a deleted command at [index], to undo [delete].
  Future<void> restore(Command command, int index) async {
    final commands = [...state];
    commands.insert(index.clamp(0, commands.length), command);
    await _save(commands);
  }

  /// The commands whose action uses the list at [path].
  List<Command> usingList(String path) => [
    for (final command in state)
      if (command.action?.listPath == path) command,
  ];

  /// Deletes [commands] in one save, e.g. along with the list they use.
  Future<void> deleteAll(Iterable<Command> commands) async {
    final ids = {for (final command in commands) command.id};
    await _save([
      for (final command in state)
        if (!ids.contains(command.id)) command,
    ]);
  }

  /// Saves [commands] as the whole set, e.g. to put back what [deleteAll]
  /// removed when what followed it failed.
  Future<void> replaceAll(List<Command> commands) => _save(commands);

  /// Points every command using the list at [oldPath] to [newPath], after
  /// the list is renamed.
  Future<void> moveList(String oldPath, String newPath) async {
    if (usingList(oldPath).isEmpty) return;
    await _save([
      for (final command in state)
        if (command.action case final action? when action.listPath == oldPath)
          command.copyWith(action: action.withListPath(newPath))
        else
          command,
    ]);
  }

  void _check(Command command, {Command? editing}) {
    final problem =
        nameProblem(command.name) ??
        actionProblem(command.action) ??
        chainProblem(command.chain, editing: editing);
    if (problem != null) throw ArgumentError(problem);
  }

  /// Saves first, so the pad never shows a command that wasn't kept.
  Future<void> _save(List<Command> commands) async {
    await _commands.write(commands);
    emit(List.unmodifiable(commands));
  }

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
