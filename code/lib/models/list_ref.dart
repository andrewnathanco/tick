/// A list in the vault: its file and display name.
class ListRef {
  const ListRef({required this.path, required this.name});

  /// The list at [path], named after its file.
  ListRef.fromPath(this.path) : name = _nameOf(path);

  /// The folder every list is in, the Inbox included.
  static const folder = 'Tick/Lists';

  /// Where the Inbox lives: quick capture's default, always there.
  static const inboxPath = '$folder/Inbox.md';

  static const inbox = ListRef(path: inboxPath, name: 'Inbox');

  static String _nameOf(String path) {
    final file = path.split('/').last;
    return file.toLowerCase().endsWith('.md')
        ? file.substring(0, file.length - '.md'.length)
        : file;
  }

  /// e.g. `Tick/Lists/Inbox.md` or `Tick/Lists/Groceries.md`.
  final String path;

  /// The file name without `.md`, e.g. `Groceries`.
  final String name;

  bool get isInbox => path == inboxPath;

  @override
  bool operator ==(Object other) =>
      other is ListRef && other.path == path && other.name == name;

  @override
  int get hashCode => Object.hash(path, name);

  @override
  String toString() => 'ListRef($path)';
}
