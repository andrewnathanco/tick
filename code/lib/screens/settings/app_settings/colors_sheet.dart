import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/palette_cubit.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';
import 'package:tick/theme/tick_palette.dart';

/// The open vault's colors: an accent every color is worked out from, and
/// each color set by hand on top, for the mode showing (light or dark).
/// Changes apply and save straight away.
Future<void> showColorsSheet(BuildContext context) =>
    showAppSheet(context, title: 'Colors', child: const ColorsSettings());

/// Accents to pick from, so most people never type a color.
const accentChoices = [
  Color(0xFF673AB7), // deep purple, Tick's own
  Color(0xFF3F51B5), // indigo
  Color(0xFF2196F3), // blue
  Color(0xFF009688), // teal
  Color(0xFF4CAF50), // green
  Color(0xFF8BC34A), // light green
  Color(0xFFFFC107), // amber
  Color(0xFFFF9800), // orange
  Color(0xFFF44336), // red
  Color(0xFFE91E63), // pink
  Color(0xFF795548), // brown
  Color(0xFF607D8B), // blue grey
];

/// Needs a [PaletteCubit] above it.
class ColorsSettings extends StatelessWidget {
  const ColorsSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.watch<PaletteCubit>().state;
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final scheme = palette.scheme(brightness);
    final custom = palette.setFor(brightness);
    final mode = brightness == Brightness.light ? 'light' : 'dark';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSection(
          title: 'Accent',
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final accent in accentChoices)
                    ColorSwatchButton(
                      color: accent,
                      selected: accent == palette.seed,
                      onTap: () => _save(context, palette.withSeed(accent)),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SettingsHint('Every color below is worked out from the accent.'),
        SettingsSection(
          title: 'Colors in $mode mode',
          children: [
            for (final role in ColorRole.values)
              ListTile(
                key: ValueKey(role),
                leading: _Dot(role.of(scheme)),
                title: Text(role.label),
                subtitle: Text(role.usedFor),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    if (custom.containsKey(role))
                      Text(
                        'Custom',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    Icon(
                      Icons.chevron_right,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                onTap: () => _editRole(context, role, scheme, custom),
              ),
          ],
        ),
        SettingsHint(
          'Switch to ${mode == 'light' ? 'dark' : 'light'} mode to change '
          'its colors. Colors are saved in this vault.',
        ),
        if (palette != const TickPalette())
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: TextButton(
              onPressed: () => _reset(context),
              child: const Text('Back to Tick\'s colors'),
            ),
          ),
      ],
    );
  }

  Future<void> _editRole(
    BuildContext context,
    ColorRole role,
    ColorScheme scheme,
    Map<ColorRole, Color> custom,
  ) async {
    final cubit = context.read<PaletteCubit>();
    final brightness = Theme.of(context).brightness;
    final picked = await showAppSheet<({Color? color})>(
      context,
      title: role.label,
      child: ColorEditor(
        color: role.of(scheme),
        isCustom: custom.containsKey(role),
      ),
    );
    if (picked == null || !context.mounted) return;
    await _save(context, cubit.state.withRole(brightness, role, picked.color));
  }

  Future<void> _save(BuildContext context, TickPalette palette) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await context.read<PaletteCubit>().setPalette(palette)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Couldn\'t save the colors')),
      );
    }
  }

  Future<void> _reset(BuildContext context) =>
      _save(context, const TickPalette());
}

/// Picks one color: typed as `#RRGGBB`, or tapped from the accents. Closes
/// with the color, or with null to go back to the one worked out from the
/// accent.
class ColorEditor extends StatefulWidget {
  const ColorEditor({super.key, required this.color, required this.isCustom});

  /// The color now.
  final Color color;

  /// Whether it was set by hand, to offer going back.
  final bool isCustom;

  @override
  State<ColorEditor> createState() => _ColorEditorState();
}

class _ColorEditorState extends State<ColorEditor> {
  late final _hex = TextEditingController(text: TickPalette.hex(widget.color));

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  Color? get _typed => TickPalette.parseHex(_hex.text);

  void _done(Color? color) =>
      Navigator.of(context).pop<({Color? color})>((color: color));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _hex,
      builder: (context, _) {
        final typed = _typed;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            TextField(
              controller: _hex,
              autocorrect: false,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Hex',
                hintText: '#RRGGBB',
                border: const OutlineInputBorder(),
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _Dot(typed ?? widget.color),
                ),
                errorText: typed == null ? 'Use #RRGGBB, like #3D5AFE' : null,
              ),
              onSubmitted: (_) {
                if (typed != null) _done(typed);
              },
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final color in [...accentChoices, _black, _white])
                  ColorSwatchButton(
                    color: color,
                    selected: color == typed,
                    onTap: () => _hex.text = TickPalette.hex(color),
                  ),
              ],
            ),
            FilledButton(
              onPressed: typed == null ? null : () => _done(typed),
              child: const Text('Use this color'),
            ),
            if (widget.isCustom)
              TextButton(
                onPressed: () => _done(null),
                child: const Text('Work it out from the accent'),
              ),
          ],
        );
      },
    );
  }

  static const _black = Color(0xFF000000);
  static const _white = Color(0xFFFFFFFF);
}

/// A round swatch of [color], ringed when [selected].
class ColorSwatchButton extends StatelessWidget {
  const ColorSwatchButton({
    super.key,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: TickPalette.hex(color),
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: Container(
          width: 40,
          height: 40,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? colors.onSurface : Colors.transparent,
              width: 2,
            ),
          ),
          child: _Dot(color, size: 30),
        ),
      ),
    );
  }
}

/// A filled circle of [color], outlined so it shows on any background.
class _Dot extends StatelessWidget {
  const _Dot(this.color, {this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Theme.of(context).colorScheme.outline),
    ),
  );
}
