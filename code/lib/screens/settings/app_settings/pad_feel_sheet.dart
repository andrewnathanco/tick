import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/models/pad_feel.dart';
import 'package:tick/screens/commands/record_chain_screen.dart';

/// Sliders for the pad's timings, saved for this device.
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
    // brought within range, as it's saved (actions before editing)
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        _TimingSlider(
          label: 'Select a dot',
          hint: 'How long to rest on a dot to add it.',
          value: _feel.hold,
          range: PadFeel.holdRange,
          onChanged: (value) =>
              setState(() => _feel = _feel.copyWith(hold: value)),
          onChangeEnd: (value) => _save(_feel.copyWith(hold: value)),
        ),
        _TimingSlider(
          label: 'Show a list\'s actions',
          hint:
              'How long to hold on the last dot of a command that picks a '
              'list, to show what to do with it. Always shorter than editing.',
          value: _feel.layer,
          range: PadFeel.layerRange,
          onChanged: (value) =>
              setState(() => _feel = _feel.copyWith(layer: value)),
          onChangeEnd: (value) => _save(_feel.copyWith(layer: value)),
        ),
        _TimingSlider(
          label: 'Edit a command',
          hint: 'How long to hold on the last dot to edit its command.',
          value: _feel.lockIn,
          range: PadFeel.lockInRange,
          onChanged: (value) =>
              setState(() => _feel = _feel.copyWith(lockIn: value)),
          onChangeEnd: (value) => _save(_feel.copyWith(lockIn: value)),
        ),
        _TimingSlider(
          label: 'Open search or settings',
          hint: 'How long to hold on them to open them.',
          value: _feel.open,
          range: PadFeel.openRange,
          onChanged: (value) =>
              setState(() => _feel = _feel.copyWith(open: value)),
          onChangeEnd: (value) => _save(_feel.copyWith(open: value)),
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

    return Column(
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
    );
  }
}
