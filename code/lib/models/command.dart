/// A command: a name and the chain of dots that triggers it.
class Command {
  const Command({required this.id, required this.name, required this.chain});

  final String id;
  final String name;

  /// Cell indices in order, e.g. `[10, 7, 4]`.
  final List<int> chain;
}
