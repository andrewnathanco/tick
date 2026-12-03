/// A vault: a folder of lists.
///
/// Most vaults are folders in Tick's own space. A linked vault is a folder
/// elsewhere that the user picked, such as an Obsidian vault in iCloud
/// Drive; Tick keeps a [bookmark] (iOS's saved permission) to reach it.
class Vault {
  const Vault({required this.id, required this.name, this.bookmark});

  /// The folder's name for a vault in Tick's space; `linked:…` for a
  /// linked vault.
  final String id;
  final String name;

  /// For a linked vault, the saved permission to open its folder.
  final String? bookmark;

  bool get isLinked => bookmark != null;

  static const linkedPrefix = 'linked:';
}
