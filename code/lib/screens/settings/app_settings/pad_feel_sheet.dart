import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/models/pad_feel.dart';
import 'package:tick/screens/commands/record_chain_screen.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// Sliders for the pad's timings, saved for this device: one section for
/// command dots and one for the system buttons (lists and settings).
Future<void> showPadFeelSheet(BuildContext context) =>
    showAppSheet(context, title: 'Pad feel', child: const PadFeelSettings());

/// Needs a [DeviceSettingsCubit] above it.
class PadFeelSettings extends StatefulWidget {
  const PadFeelSettings({super.key});

  @override
  State<PadFeelSettings> createState() => _PadFeelSettingsState();
}

class _PadFeelSettingsState extends State<PadFeelSettings> {
  /// What the sliders show while dragging; saved when they're let go.
  late PadFeel _feel = context.read<DeviceSettingsCubit>().state;

  Future<void> _save(PadFeel feel) async {
    final messenger = ScaffoldMessenger.of(context);
    // brought within range, as it's saved (each kept in order)
    setState(() => _feel = feel.clamped());
    if (!await context.read<DeviceSettingsCubit>().setPadFeel(feel)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Couldn\'t save. It applies until Tick '
            'restarts.',
          ),
        ),
      );
    }
  }

  /// Shows a slider's value while it's dragged, before it's saved.
  void _show([DotFeel? dot, ButtonFeel? button]) =>
      setState(() => _feel = _feel.copyWith(dot: dot, button: button));

  Future<void> _saveDot(DotFeel dot) => _save(_feel.copyWith(dot: dot));

  Future<void> _saveButton(ButtonFeel button) =>
      _save(_feel.copyWith(button: button));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        SettingsSection(
          title: 'Command dots',
          children: [
            _TimingSlider(
              label: 'Select',
              hint: 'Short. How long to rest on a dot to add it.',
              value: _feel.dot.select,
              range: DotFeel.selectRange,
              onChanged: (value) => _show(_feel.dot.copyWith(select: value)),
              onChangeEnd: (value) =>
                  _saveDot(_feel.dot.copyWith(select: value)),
            ),
            _TimingSlider(
              label: 'Show a list\'s actions',
              hint:
                  'Medium. How long to hold on the last dot of a command '
                  'that picks a list, to show what to do with it. Always '
                  'shorter than editing.',
              value: _feel.dot.layer,
              range: DotFeel.layerRange,
              onChanged: (value) => _show(_feel.dot.copyWith(layer: value)),
              onChangeEnd: (value) =>
                  _saveDot(_feel.dot.copyWith(layer: value)),
            ),
            _TimingSlider(
              label: 'Edit a command',
              hint:
                  'Long. How long to hold on the last dot to edit its '
                  'command.',
              value: _feel.dot.edit,
              range: DotFeel.editRange,
              onChanged: (value) => _show(_feel.dot.copyWith(edit: value)),
              onChangeEnd: (value) => _saveDot(_feel.dot.copyWith(edit: value)),
            ),
          ],
        ),
        const SettingsHint('Letting go on a dot runs its command.'),
        SettingsSection(
          title: 'Lists and settings buttons',
          children: [
            _TimingSlider(
              label: 'Quick press',
              hint:
                  'Short. How long to rest on a button before letting go '
                  'opens it.',
              value: _feel.button.quick,
              range: ButtonFeel.quickRange,
              onChanged: (value) =>
                  _show(null, _feel.button.copyWith(quick: value)),
              onChangeEnd: (value) =>
                  _saveButton(_feel.button.copyWith(quick: value)),
            ),
            _TimingSlider(
              label: 'Hold',
              hint:
                  'Medium. How long to hold on a button for its hold '
                  'action, like the app\'s settings. Always longer than a '
                  'quick press.',
              value: _feel.button.hold,
              range: ButtonFeel.holdRange,
              onChanged: (value) =>
                  _show(null, _feel.button.copyWith(hold: value)),
              onChangeEnd: (value) =>
                  _saveButton(_feel.button.copyWith(hold: value)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Try it',
          icon: Icons.touch_app_outlined,
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: () => recordChain(context, practice: true),
        ),
        AppButton(
          label: 'Reset to defaults',
          variant: AppButtonVariant.text,
          fullWidth: true,
          onPressed: _feel == const PadFeel()
              ? null
              : () => _save(const PadFeel()),
        ),
      ],
    );
  }
}

class _TimingSlider extends StatelessWidget {
  const _TimingSlider({
    required this.label,
    required this.hint,
    required this.value,
    required this.range,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String label;
  final String hint;
  final Duration value;
  final ({int min, int max}) range;
  final ValueChanged<Duration> onChanged;
  final ValueChanged<Duration> onChangeEnd;

  /// Sliders move in steps of this many milliseconds.
  static const _step = 10;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Duration toDuration(double ms) => Duration(milliseconds: ms.round());

    // inside a settings section's card
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
              Text(
                '${value.inMilliseconds} ms',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Slider(
            value: value.inMilliseconds.clamp(range.min, range.max).toDouble(),
            min: range.min.toDouble(),
            max: range.max.toDouble(),
            divisions: (range.max - range.min) ~/ _step,
            label: '${value.inMilliseconds} ms',
            semanticFormatterCallback: (ms) =>
                '$label: ${ms.round()} milliseconds',
            onChanged: (ms) => onChanged(toDuration(ms)),
            onChangeEnd: (ms) => onChangeEnd(toDuration(ms)),
          ),
        ],
      ),
    );
  }
}
