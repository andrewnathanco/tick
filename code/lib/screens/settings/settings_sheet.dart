import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/screens/settings/widgets/settings_section.dart';

/// Opens the app's settings in a bottom sheet.
Future<void> showSettingsSheet(BuildContext context) =>
    showAppSheet(context, title: 'Settings', child: const SettingsSheet());

/// The body of the settings sheet.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SettingsSection(
          title: 'Vault',
          children: [
            SettingsTile(
              icon: Icons.swap_horiz,
              label: 'Switch vault',
              onTap: () {
                final app = context.read<AppCubit>();
                Navigator.of(context).pop(); // close the sheet
                app.clearVault(); // back to the vault picker
              },
            ),
          ],
        ),
        // placeholders: these don't do anything yet
        const SettingsSection(
          title: 'Command pad',
          children: [
            SettingsTile(icon: Icons.grid_view, label: 'Commands'),
            SettingsTile(icon: Icons.timer_outlined, label: 'Hold timings'),
          ],
        ),
      ],
    );
  }
}
