import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tick/models/command.dart';

/// The open store's commands.
class CommandsCubit extends Cubit<List<Command>> {
  CommandsCubit([List<Command>? commands]) : super(commands ?? sampleCommands);

  /// The command whose chain is exactly [chain], or null if there's none.
  Command? find(List<int> chain) {
    for (final command in state) {
      if (listEquals(command.chain, chain)) return command;
    }
    return null;
  }
}

/// Hard-coded until commands are saved per store. Chains assume the 5-row
/// grid, where 9, 10 and 11 are the dots just above the button.
const sampleCommands = [
  Command(id: 'up', name: 'Sample: up', chain: [10, 7]),
  Command(id: 'up-up', name: 'Sample: up up', chain: [10, 7, 4]),
  Command(id: 'left-hook', name: 'Sample: left hook', chain: [10, 6]),
  Command(id: 'right-side', name: 'Sample: right side', chain: [11, 8, 5]),
];
