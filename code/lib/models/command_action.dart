import 'package:material_ui/material_ui.dart';
import 'package:tick/models/list_ref.dart';
import 'package:tick/models/pad_target.dart';

export 'package:tick/models/pad_target.dart';

part 'command_actions/add_to_list_action.dart';
part 'command_actions/create_list_action.dart';
part 'command_actions/open_list_action.dart';
part 'command_actions/select_list_action.dart';

/// What a command does when its chain is locked in. Each kind of action is
/// in its own file under `command_actions/`.
sealed class CommandAction {
  const CommandAction();

  /// A short description, e.g. "Open Groceries".
  String get description;

  IconData get icon;

  /// The list the action works on, if it uses one.
  String? get listPath;

  /// What the action picks for the pad's next layer, or null if it runs
  /// straight away. See [PadTarget].
  PadTarget? get target => null;

  /// The same action, pointed at [path] instead (after a list is renamed).
  CommandAction withListPath(String path);
}
