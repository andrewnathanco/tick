import 'package:material_ui/material_ui.dart';
import 'package:tick/models/command_action.dart';

/// Something a command picks for the next layer of the pad to act on: once
/// it's locked in, the pad shows the [TargetAction]s that take its [kind].
///
/// Lists are the only kind for now; views, items and more are planned.
sealed class PadTarget {
  const PadTarget();

  TargetKind get kind;

  /// What letting go runs when no action was picked.
  TargetAction get defaultAction;
}

/// The kinds of [PadTarget], each with its own set of [TargetAction]s.
enum TargetKind { list }

/// A list, picked by its file.
class ListTarget extends PadTarget {
  const ListTarget(this.path);

  final String path;

  @override
  TargetKind get kind => TargetKind.list;

  @override
  TargetAction get defaultAction => TargetAction.open;

  @override
  bool operator ==(Object other) => other is ListTarget && other.path == path;

  @override
  int get hashCode => Object.hash(ListTarget, path);
}

/// Something done to a picked target. Each takes one [kind] of target, and
/// has the same dot for every target of that kind (see [ActionLayout]), so
/// "pick a list, then add" ends with the same movement for every list.
enum TargetAction {
  open(TargetKind.list, 'Open', Icons.list_alt, defaultDot: 4),
  add(TargetKind.list, 'Add', Icons.add_task, defaultDot: 7);

  const TargetAction(
    this.kind,
    this.label,
    this.icon, {
    required this.defaultDot,
  });

  final TargetKind kind;
  final String label;
  final IconData icon;

  /// Its dot until it's moved (see [ActionLayout]).
  final int defaultDot;

  /// What it does to [target], as a command action.
  CommandAction on(PadTarget target) => switch ((this, target)) {
    (open, ListTarget(:final path)) => OpenListAction(path),
    (add, ListTarget(:final path)) => AddToListAction(path),
  };
}

/// Which dot each [TargetAction] is on, the same for every target of its
/// kind. (A target's own extras, on the dots left free, are planned.)
class ActionLayout {
  const ActionLayout([this.moved = const {}]);

  /// Actions moved from their [TargetAction.defaultDot].
  final Map<TargetAction, int> moved;

  int dotOf(TargetAction action) => moved[action] ?? action.defaultDot;

  /// The actions that take [kind], by dot.
  Map<int, TargetAction> forKind(TargetKind kind) => {
    for (final action in TargetAction.values)
      if (action.kind == kind) dotOf(action): action,
  };
}
