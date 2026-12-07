import 'dart:math';

import 'package:yaml/yaml.dart';

/// One task in a list: `- [ ] Buy milk` or `- [x] Call dentist`, with when
/// Tick added and last changed it, written as Dataview inline fields, and
/// its ID, written as an Obsidian block ID at the end of the line:
/// `- [ ] Buy milk [added:: 2026-12-03T14:32] [updated:: 2026-12-04T09:10] ^t3k9a2`.
class TaskItem {
  const TaskItem(
    this.text, {
    this.done = false,
    this.added,
    this.updated,
    this.id,
  });

  /// The words, without the `[added:: …]` and `[updated:: …]` fields or
  /// the ID.
  final String text;
  final bool done;

  /// When it was added in Tick. Null for items from before this was
  /// recorded, or written by another app.
  final DateTime? added;

  /// When it was last edited or ticked in Tick. Null if it hasn't been
  /// since it was added. Edits made in other apps don't change it.
  final DateTime? updated;

  /// What Tick finds the item by: unique in its list, and kept through
  /// edits. Written as an Obsidian block ID (`^t3k9a2`), so the item can be
  /// linked to as `[[Groceries#^t3k9a2]]`.
  ///
  /// Null only in a file Tick hasn't given IDs to yet (lines written in
  /// another app): [ListsRepository] gives every item one as it reads.
  final String? id;

  @override
  bool operator ==(Object other) =>
      other is TaskItem &&
      other.text == text &&
      other.done == done &&
      other.added == added &&
      other.updated == updated &&
      other.id == id;

  @override
  int get hashCode => Object.hash(text, done, added, updated, id);

  @override
  String toString() =>
      'TaskItem(${done ? 'x' : ' '} $text${id == null ? '' : ' ^$id'}'
      '${added == null ? '' : ' added $added'}'
      '${updated == null ? '' : ' updated $updated'})';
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
                rest: match[4]!,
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
      if (line is _TaskLine) line.item,
  ];

  /// The index of the item with [id], or -1 if there's none.
  int indexOf(String id) => items.indexWhere((item) => item.id == id);

  /// Whether some item has no ID, or the same ID as one above it.
  bool get needsIds {
    final seen = <String>{};
    return items.any((item) => item.id == null || !seen.add(item.id!));
  }

  /// Gives an ID to every item without one, and a new one to each item
  /// with the same ID as one above it (a line copied in Obsidian, say).
  /// Nothing else on those lines changes, and other lines aren't touched.
  ///
  /// IDs come from [newId] (see [randomId]); one already in the list is
  /// passed over.
  TaskList withIds(String Function() newId) {
    if (!needsIds) return this;
    final taken = {for (final item in items) ?item.id};
    final seen = <String>{};
    final lines = [
      for (final line in _lines)
        if (line is _TaskLine && (line.id == null || !seen.add(line.id!)))
          line.withId(_fresh(newId, taken))
        else
          line,
    ];
    return TaskList._(lines, _lineBreak, _endsWithLineBreak);
  }

  /// An ID from [newId] not in [taken], which it's then added to.
  static String _fresh(String Function() newId, Set<String> taken) {
    while (true) {
      final id = newId();
      if (taken.add(id)) return id;
    }
  }

  /// A new item ID, like Obsidian's own: 6 lowercase letters and digits.
  static String randomId([Random? random]) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final r = random ?? _random;
    return String.fromCharCodes([
      for (var i = 0; i < 6; i++) chars.codeUnitAt(r.nextInt(chars.length)),
    ]);
  }

  static final _random = Random();

  String toMarkdown() {
    final text = _lines.map((line) => line.toText()).join(_lineBreak);
    return _endsWithLineBreak ? '$text$_lineBreak' : text;
  }

  /// Adds an unchecked item after the last task in the file, or at the end
  /// if there are none yet, stamped as added [now] (if given) and with [id]
  /// (if given). Line breaks in [text] become spaces.
  TaskList addItem(String text, {DateTime? now, String? id}) =>
      insertItem(items.length, TaskItem(text, added: now, id: id));

  /// Puts [item] in as item [index]: before the task now at [index], or
  /// after the last task if [index] is past the end. Line breaks in its text
  /// become spaces.
  TaskList insertItem(int index, TaskItem item) => _insert(
    index,
    _TaskLine(
      prefix: '- ',
      box: item.done ? 'x' : ' ',
      gap: ' ',
      rest: _TaskLine.compose(
        _clean(item.text),
        item.added,
        item.updated,
        item.id,
      ),
    ),
  );

  /// Item [index]'s line exactly as written, to put back with [insertLine]
  /// (e.g. to undo a delete without losing its indent, bullet or fields).
  String lineOf(int index) => _lines[_lineOfItem(index)].toText();

  /// Puts back a task [line] from [lineOf] as item [index], placed as in
  /// [insertItem].
  TaskList insertLine(int index, String line) {
    final match = _taskPattern.firstMatch(line);
    if (match == null) {
      throw ArgumentError.value(line, 'line', 'is not a task line');
    }
    return _insert(
      index,
      _TaskLine(
        prefix: match[1]!,
        box: match[2]!,
        gap: match[3]!,
        rest: match[4]!,
      ),
    );
  }

  TaskList _insert(int index, _TaskLine line) {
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

  /// Changes item [index]'s text, keeping its bullet, indent, box, ID and
  /// when it was added, and stamps it updated [now] (if given). Line breaks
  /// in [text] become spaces.
  TaskList editItem(int index, String text, {DateTime? now}) =>
      _replaceItem(index, (line) {
        final item = line.item;
        return line.withRest(
          _TaskLine.compose(
            _clean(text),
            item.added,
            now ?? item.updated,
            item.id,
          ),
        );
      });

  /// Checks or unchecks item [index], and stamps it updated [now] (if
  /// given). An item already that way is left exactly as it was.
  TaskList setDone(int index, bool done, {DateTime? now}) =>
      _replaceItem(index, (line) {
        if (line.done == done) return line;
        final checked = line.copyWith(box: done ? 'x' : ' ');
        if (now == null) return checked;
        final item = line.item;
        return checked.withRest(
          _TaskLine.compose(item.text, item.added, now, item.id),
        );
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

  /// Where the frontmatter is: the lines of its opening and closing `---`,
  /// or null if the file has none.
  ({int open, int close})? get _frontmatter {
    if (_lines.isEmpty || _lines.first.toText() != '---') return null;
    for (var i = 1; i < _lines.length; i++) {
      if (_lines[i].toText() == '---') return (open: 0, close: i);
    }
    return null;
  }

  /// The frontmatter's properties (Obsidian's name for them), read as
  /// YAML. Empty if there's no frontmatter, or it isn't a YAML map.
  Map<String, Object?> get properties {
    final block = _frontmatter;
    if (block == null) return const {};
    final yaml = _lines
        .sublist(block.open + 1, block.close)
        .map((line) => line.toText())
        .join('\n');
    try {
      final parsed = loadYaml(yaml);
      if (parsed is! Map) return const {};
      return {
        for (final MapEntry(:key, :value) in parsed.entries)
          if (key is String) key: value,
      };
    } on YamlException {
      return const {}; // broken: as if there were none
    }
  }

  /// Sets property [key] to [value], a YAML value written as it should
  /// appear (`true`, `[a, b]`), or removes it if [value] is null. Every
  /// other line stays as written.
  ///
  /// A property already there is replaced along with any lines that
  /// continue it (an indented list, say); a new one goes at the end of the
  /// frontmatter. A file without frontmatter gets some, and frontmatter
  /// left empty is removed.
  TaskList setProperty(String key, String? value) {
    final lines = [..._lines];
    final line = value == null ? null : _RawLine('$key: $value');
    final block = _frontmatter;

    if (block == null) {
      if (line == null) return this;
      lines.insertAll(0, [const _RawLine('---'), line, const _RawLine('---')]);
      return TaskList._(
        lines,
        _lineBreak,
        _lines.isEmpty || _endsWithLineBreak,
      );
    }

    final keyPattern = RegExp('^${RegExp.escape(key)}\\s*:');
    final start = lines.indexWhere(
      (line) => keyPattern.hasMatch(line.toText()),
      block.open + 1,
    );
    if (start == -1 || start >= block.close) {
      if (line != null) lines.insert(block.close, line);
    } else {
      // the lines that continue it: indented, or an unindented list
      var end = start + 1;
      while (end < block.close) {
        final text = lines[end].toText();
        if (!text.startsWith(RegExp(r'[ \t]|- '))) break;
        end++;
      }
      lines.replaceRange(start, end, [?line]);
    }

    // `---` then `---`: nothing left in it
    if (lines.length > 1 && lines[1].toText() == '---') {
      lines.removeRange(0, 2);
    }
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
    required this.rest,
  });

  /// Indent and bullet, e.g. `- ` or `  * `.
  final String prefix;

  /// What's inside the brackets: ` `, `x` or `X`.
  final String box;

  /// The space after `]`, or empty.
  final String gap;

  /// Everything after the box: the text, with any fields, as written.
  final String rest;

  bool get done => box != ' ';

  /// `[added:: 2026-12-03T14:32]` or `[updated:: …]`, anywhere in the line.
  static final _field = RegExp(r'\s*\[(added|updated)::\s*([^\]]*?)\s*\]');

  /// An Obsidian block ID, `^t3k9a2`, ending the line (after a space, or
  /// on its own).
  static final _blockId = RegExp(r'(?:^|\s+)\^([A-Za-z0-9-]+)\s*$');

  /// The block ID ending the line, if any.
  String? get id => _blockId.firstMatch(rest)?[1];

  /// The line with its block ID set to [id], replacing any it had.
  _TaskLine withId(String id) {
    final text = rest.replaceFirst(_blockId, '').trimRight();
    return withRest(text.isEmpty ? '^$id' : '$text ^$id');
  }

  /// The item, with Tick's fields and its ID taken out of its text. A field
  /// whose value isn't a date is left in the text, as it isn't one of
  /// Tick's.
  TaskItem get item {
    DateTime? added;
    DateTime? updated;
    final id = this.id;
    var found = id != null;
    final words = id == null ? rest : rest.replaceFirst(_blockId, '');
    final text = words.replaceAllMapped(_field, (match) {
      final at = DateTime.tryParse(match[2]!);
      if (at == null) return match[0]!;
      found = true;
      match[1] == 'added' ? added = at : updated = at;
      return '';
    });
    return TaskItem(
      found ? text.trimRight() : text,
      done: done,
      added: added,
      updated: updated,
      id: id,
    );
  }

  /// [text] followed by Tick's fields and the ID, for those that are set.
  static String compose(
    String text,
    DateTime? added,
    DateTime? updated,
    String? id,
  ) => [
    text,
    if (added != null) '[added:: ${_stamp(added)}]',
    if (updated != null) '[updated:: ${_stamp(updated)}]',
    if (id != null) '^$id',
  ].join(' ');

  /// Local time to the minute, e.g. `2026-12-03T14:32`.
  static String _stamp(DateTime time) {
    String two(int n) => n.toString().padLeft(2, '0');
    final t = time.toLocal();
    return '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}'
        'T${two(t.hour)}:${two(t.minute)}';
  }

  _TaskLine copyWith({String? box}) =>
      _TaskLine(prefix: prefix, box: box ?? this.box, gap: gap, rest: rest);

  _TaskLine withRest(String rest) => _TaskLine(
    prefix: prefix,
    box: box,
    // a line written as `- [ ]text` gets its space when it changes
    gap: gap.isEmpty && rest.isNotEmpty ? ' ' : gap,
    rest: rest,
  );

  @override
  String toText() => '$prefix[$box]$gap$rest';
}
