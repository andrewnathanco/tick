import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/home/widgets/command_pad.dart';
import 'package:tick/screens/home/widgets/pad_result.dart';

/// Records a chain on the real command pad, laid out exactly as on the home
/// screen, so it's drawn with the same movement that will run it. Returns
/// the chain once it's locked in, or null if closed.
Future<List<int>?> recordChain(BuildContext context) =>
    Navigator.of(context).push<List<int>>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const RecordChainScreen(),
      ),
    );

class RecordChainScreen extends StatelessWidget {
  const RecordChainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // same structure as the home screen, so the pad lands in the same place
    return Scaffold(
      body: SafeArea(
        child: CommandPad(
          onTap: () {}, // only dragging records
          onResult: (result) {
            if (result case LockedIn(:final chain)) {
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
                    'Record command',
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Drag the button through the dots, holding on each one, '
                    'then hold on the last dot to finish.',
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
