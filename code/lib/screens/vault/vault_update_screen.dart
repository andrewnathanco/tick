import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/vault_layout_cubit.dart';
import 'package:tick/components/app_button.dart';

/// Shown while a vault is being opened, until its layout is up to date:
/// asks before upgrading an out-of-date vault, and says why one can't
/// open.
class VaultUpdateScreen extends StatelessWidget {
  const VaultUpdateScreen({super.key, required this.vaultName});

  final String vaultName;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<VaultLayoutCubit>().state;
    final opening = state.stage;
    final layout = context.read<VaultLayoutCubit>();

    void chooseAnother() => context.read<AppCubit>().clearVault();

    final (:icon, :title, :message, :action) = switch (opening) {
      VaultOpening.checking || VaultOpening.ready => (
        icon: null,
        title: null,
        message: null,
        action: null,
      ),
      VaultOpening.outOfDate || VaultOpening.upgrading => (
        icon: Icons.upgrade,
        title: '"$vaultName" is out of date',
        message:
            'This version of Tick keeps its files in a new layout. Update '
            'the vault to open it. Nothing in your lists is lost.',
        action: AppButton(
          label: 'Update vault',
          isLoading: opening == VaultOpening.upgrading,
          fullWidth: true,
          onPressed: layout.upgrade,
        ),
      ),
      VaultOpening.upgradeFailed => (
        icon: Icons.error_outline,
        title: 'Couldn\'t finish updating "$vaultName"',
        message:
            'Nothing was lost. Try again to carry on from where it '
            'stopped.',
        action: AppButton(
          label: 'Try again',
          fullWidth: true,
          onPressed: layout.upgrade,
        ),
      ),
      VaultOpening.tooNew => (
        icon: Icons.new_releases_outlined,
        title: '"$vaultName" needs a newer Tick',
        message:
            'It was updated by a newer version of Tick. Update the app to '
            'open it.',
        action: null,
      ),
      VaultOpening.checkFailed => (
        icon: Icons.folder_off_outlined,
        title: 'Can\'t open "$vaultName"',
        message: 'Its files couldn\'t be read. It may have been moved.',
        action: AppButton(
          label: 'Try again',
          fullWidth: true,
          onPressed: layout.check,
        ),
      ),
    };

    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: title == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // scrolls if the changes run long on a small screen
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Icon(
                                icon,
                                size: 48,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                message!,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (state.changes.isNotEmpty) ...[
                                const SizedBox(height: 24),
                                Text(
                                  'What changes',
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 8),
                                for (final change in state.changes)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      spacing: 8,
                                      children: [
                                        const Text('•'),
                                        Expanded(
                                          child: Text(
                                            change,
                                            style: theme.textTheme.bodyMedium,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ?action,
                    const SizedBox(height: 8),
                    AppButton(
                      label: 'Choose another vault',
                      variant: AppButtonVariant.text,
                      fullWidth: true,
                      onPressed: opening == VaultOpening.upgrading
                          ? null
                          : chooseAnother,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
