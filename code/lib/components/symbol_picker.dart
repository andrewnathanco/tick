import 'package:material_ui/material_ui.dart';
import 'package:tick/models/app_symbol.dart';
import 'package:tick/components/symbol_view.dart';

/// Picks a command's or list's symbol: an emoji typed or tapped, or one of the
/// [symbolIcons].
class SymbolPicker extends StatefulWidget {
  const SymbolPicker({super.key, required this.value, required this.onChanged});

  final AppSymbol value;
  final ValueChanged<AppSymbol> onChanged;

  /// Quick picks, so most choices don't need the emoji keyboard.
  static const suggestedEmoji = [
    '📝', '✅', '🛒', '💡', '⭐', '❤️', '🔥', '📅', //
    '⏰', '📞', '✉️', '🏠', '💼', '📚', '🎵', '🍎', //
  ];

  @override
  State<SymbolPicker> createState() => _SymbolPickerState();
}

enum _Kind { emoji, icon }

class _SymbolPickerState extends State<SymbolPicker> {
  late _Kind _kind = widget.value is IconSymbol ? _Kind.icon : _Kind.emoji;
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  /// Keeps only the last character typed (a whole emoji, even one made of
  /// several code points).
  void _onTyped(String text) {
    if (text.isEmpty) return;
    final emoji = text.characters.last;
    _typed.value = TextEditingValue(
      text: emoji,
      selection: TextSelection.collapsed(offset: emoji.length),
    );
    widget.onChanged(EmojiSymbol(emoji));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    Widget choice(AppSymbol symbol) {
      final selected = symbol == widget.value;
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => widget.onChanged(symbol),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected ? colors.primaryContainer : null,
            border: selected
                ? Border.all(color: colors.primary, width: 2)
                : null,
          ),
          child: SymbolView(symbol, size: 24),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SegmentedButton<_Kind>(
          segments: const [
            ButtonSegment(value: _Kind.emoji, label: Text('Emoji')),
            ButtonSegment(value: _Kind.icon, label: Text('Icon')),
          ],
          selected: {_kind},
          onSelectionChanged: (kinds) => setState(() => _kind = kinds.single),
        ),
        if (_kind == _Kind.emoji) ...[
          TextField(
            controller: _typed,
            decoration: const InputDecoration(
              hintText: 'Type any emoji',
              border: OutlineInputBorder(),
            ),
            onChanged: _onTyped,
          ),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final emoji in SymbolPicker.suggestedEmoji)
                choice(EmojiSymbol(emoji)),
            ],
          ),
        ] else
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final name in symbolIcons.keys) choice(IconSymbol(name)),
            ],
          ),
      ],
    );
  }
}
