/// What happened on the command pad.
sealed class PadResult {
  const PadResult();
}

/// The search cell was tapped or held.
class OpenSearch extends PadResult {
  const OpenSearch();
}

/// The settings cell was tapped or held.
class OpenSettings extends PadResult {
  const OpenSettings();
}

/// A chain was locked in by holding on its last dot.
class LockedIn extends PadResult {
  const LockedIn(this.chain);

  final List<int> chain;
}

/// The button was released with a chain in progress, before locking it in.
class Cancelled extends PadResult {
  const Cancelled();
}
