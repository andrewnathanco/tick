/// One task in a list: `- [ ] Buy milk` or `- [x] Call dentist`.
class TaskItem {
  const TaskItem(this.text, {this.done = false});

  final String text;
  final bool done;

  @override
  bool operator ==(Object other) =>
      other is TaskItem && other.text == text && other.done == done;

  @override
  int get hashCode => Object.hash(text, done);

  @override
  String toString() => 'TaskItem(${done ? 'x' : ' '} $text)';
}

/// A list file: markdown with task lines, read and written without losing
/// anything else in it.
///
/// Every line Tick doesn't recognize as a task (frontmatter, headings, notes,
/// code blocks, blank lines) is kept exactly as written, and unchanged task
/// lines keep their exact spacing and bullet style. Writing back a list that
/// wasn't changed gives back the identical text.
///
/// Items are numbered in file order, from 0. Instances are immutable: the
/// change methods return a new [TaskList].
class TaskList {
  TaskList._(this._lines, this._lineBreak, this._endsWithLineBreak);

  /// An empty list, as for a new file.
  factory TaskList.empty() => TaskList.parse('');

  factory TaskList.parse(String source) {
    final lineBreak = source.contains('\r\n') ? '\r\n' : '\n';
    if (source.isEmpty) return TaskList._(const [], lineBreak, false);

    final endsWithLineBreak = source.endsWith(lineBreak);
    final raw = source.split(lineBreak);
    if (endsWithLineBreak) raw.removeLast();

    final lines = <_Line>[];
    var i = 0;

    // frontmatter: a block between --- lines at the very top
    if (raw.first == '---') {
      final end = raw.indexOf('---', 1);
      if (end > 0) {
        for (; i <= end; i++) {
          lines.add(_RawLine(raw[i]));
        }
      }
    }

    var inCodeBlock = false;
    for (; i < raw.length; i++) {
      final line = raw[i];
      final trimmed = line.trimLeft();
      if (trimmed.startsWith('```') || trimmed.startsWith('~~~')) {
        inCodeBlock = !inCodeBlock;
        lines.add(_RawLine(line));
        continue;
      }
      final match = inCodeBlock ? null : _taskPattern.firstMatch(line);
      lines.add(
        match == null
            ? _RawLine(line)
            : _TaskLine(
                prefix: match[1]!,
                box: match[2]!,
                gap: match[3]!,
                text: match[4]!,
              ),
      );
    }

    return TaskList._(lines, lineBreak, endsWithLineBreak);
  }

  /// `- [ ] text`, `* [x] text`, `  + [X] text` (indent, bullet, box, text).
  static final _taskPattern = RegExp(r'^(\s*[-*+]\s+)\[([ xX])\](\s?)(.*)$');

  final List<_Line> _lines;
  final String _lineBreak;
  final bool _endsWithLineBreak;

  List<TaskItem> get items => [
    for (final line in _lines)
      if (line is _TaskLine) TaskItem(line.text, done: line.done),
  ];

  String toMarkdown() {
    final text = _lines.map((line) => line.toText()).join(_lineBreak);
    return _endsWithLineBreak ? '$text$_lineBreak' : text;
  }

  /// Adds an unchecked item after the last task in the file, or at the end
  /// if there are none yet. Line breaks in [text] become spaces.
  TaskList addItem(String text) => insertItem(items.length, TaskItem(text));

  /// Puts [item] back as item [index]: before the task now at [index], or
  /// after the last task if [index] is past the end. Used to undo a delete.
  /// Line breaks in its text become spaces.
  TaskList insertItem(int index, TaskItem item) {
    final line = _TaskLine(
      prefix: '- ',
      box: item.done ? 'x' : ' ',
      gap: ' ',
      text: _clean(item.text),
    );

    final int at;
    if (index >= 0 && index < items.length) {
      at = _lineOfItem(index);
    } else {
      final lastTask = _lines.lastIndexWhere((line) => line is _TaskLine);
      at = lastTask == -1 ? _lines.length : lastTask + 1;
    }
    return TaskList._(
      [..._lines]..insert(at, line),
      _lineBreak,
      // a new file gets a final line break
      _lines.isEmpty || _endsWithLineBreak,
    );
  }

  /// Changes item [index]'s text, keeping its bullet, indent and box. Line
  /// breaks in [text] become spaces.
  TaskList editItem(int index, String text) =>
      _replaceItem(index, (line) => line.copyWith(text: _clean(text)));

  /// Checks or unchecks item [index].
  TaskList setDone(int index, bool done) => _replaceItem(index, (line) {
    if (line.done == done) return line;
    return line.copyWith(box: done ? 'x' : ' ');
  });

  /// Removes item [index], leaving every other line as it was.
  TaskList removeItem(int index) {
    final at = _lineOfItem(index);
    return TaskList._(
      [..._lines]..removeAt(at),
      _lineBreak,
      _endsWithLineBreak,
    );
  }

  TaskList _replaceItem(int index, _TaskLine Function(_TaskLine) change) {
    final at = _lineOfItem(index);
    final lines = [..._lines];
    lines[at] = change(lines[at] as _TaskLine);
    return TaskList._(lines, _lineBreak, _endsWithLineBreak);
  }

  static String _clean(String text) =>
      text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

  int _lineOfItem(int index) {
    var seen = 0;
    for (var i = 0; i < _lines.length; i++) {
      if (_lines[i] is! _TaskLine) continue;
      if (seen == index) return i;
      seen++;
    }
    throw RangeError.index(index, items, 'index');
  }
}

sealed class _Line {
  const _Line();

  String toText();
}

/// A line kept exactly as written.
class _RawLine extends _Line {
  const _RawLine(this.text);

  final String text;

  @override
  String toText() => text;
}

class _TaskLine extends _Line {
  const _TaskLine({
    required this.prefix,
    required this.box,
    required this.gap,
    required this.text,
  });

  /// Indent and bullet, e.g. `- ` or `  * `.
  final String prefix;

  /// What's inside the brackets: ` `, `x` or `X`.
  final String box;

  /// The space after `]`, or empty.
  final String gap;
  final String text;

  bool get done => box != ' ';

  _TaskLine copyWith({String? box, String? text}) => _TaskLine(
    prefix: prefix,
    box: box ?? this.box,
    gap: gap,
    text: text ?? this.text,
  );

  @override
  String toText() => '$prefix[$box]$gap$text';
}
