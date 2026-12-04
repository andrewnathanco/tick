/// What happened on the command pad.
sealed class PadResult {
  const PadResult();
}

/// The lists cell was tapped or held: pick a list to show.
class OpenPickList extends PadResult {
  const OpenPickList();
}

/// Opens search. Nothing on the pad sends it for now: search is waiting
/// for a new place.
class OpenSearch extends PadResult {
  const OpenSearch();
}

/// The chain was held on its last dot: edit its command, or make one for
/// it if it has none.
class EditCommand extends PadResult {
  const EditCommand(this.chain);

  final List<int> chain;
}

/// The settings cell was tapped or held.
class OpenSettings extends PadResult {
  const OpenSettings();
}

/// A chain was let go of: run its command, or offer to make one.
class LockedIn extends PadResult {
  const LockedIn(this.chain);

  final List<int> chain;
}
