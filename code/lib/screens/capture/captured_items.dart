/// Turns what was typed or pasted into quick capture into items: one per
/// non-empty line, trimmed.
///
/// Pasted lists are cleaned up, so `- milk`, `* milk`, `1. milk` and
/// `- [ ] milk` all become `milk`.
List<String> capturedItems(String text) => [
  for (final line in text.split(RegExp(r'\r?\n')))
    if (_clean(line) case final item when item.isNotEmpty) item,
];

/// A leading bullet or number, optionally followed by a checkbox.
final _listMarker = RegExp(r'^(?:[-*+]|\d+[.)])\s+(?:\[[ xX]\]\s*)?');

String _clean(String line) => line.trim().replaceFirst(_listMarker, '').trim();
