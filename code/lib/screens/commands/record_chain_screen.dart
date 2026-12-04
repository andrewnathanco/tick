import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/screens/home/widgets/command_pad.dart';
import 'package:tick/screens/home/widgets/pad_result.dart';

/// Records a chain on the real command pad, laid out exactly as on the home
/// screen and with the same timings, so it's drawn with the same movement
/// that will run it. Returns the chain once it's locked in, or null if
/// closed.
///
/// With [practice], it's a place to try the pad's timings instead: same
/// pad, different words.
Future<List<int>?> recordChain(BuildContext context, {bool practice = false}) =>
    Navigator.of(context).push<List<int>>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => RecordChainScreen(practice: practice),
      ),
    );

class RecordChainScreen extends StatelessWidget {
  const RecordChainScreen({super.key, this.practice = false});

  final bool practice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final feel = context.watch<DeviceSettingsCubit>().state;

    // same structure as the home screen, so the pad lands in the same place
    return Scaffold(
      body: SafeArea(
        child: CommandPad(
          onTap: () {}, // only dragging records
          holdDuration: feel.hold,
          closeDuration: feel.lockIn,
          openDuration: feel.open,
          onResult: (result) {
            // letting go or holding on the last dot both record the
            // chain: there's nothing here to edit
            if (result
                case LockedIn(:final chain) || EditCommand(:final chain)) {
              Navigator.of(context).pop(chain);
            }
            // search and settings do nothing here
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Cancel',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
                  child: Text(
                    practice ? 'Try the pad' : 'Record command',
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    practice
                        ? 'Drag the button through the dots to feel the new '
                              'timings. Nothing is saved or run.'
                        : 'Drag the button through the dots, holding on each '
                              'one, then hold on the last dot to finish.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
