import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/models/vault.dart';
import 'package:tick/screens/vault/create_vault_sheet.dart';
import 'package:tick/screens/vault/cubit/vaults_cubit.dart';
import 'package:tick/screens/vault/vault_list.dart';

class VaultScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          VaultsCubit(context.read<VaultsRepository>())..load(),
      child: const _VaultView(),
    );
  }
}

class _VaultView extends StatelessWidget {
  const _VaultView();

  Future<void> _create(BuildContext context) async {
    final vaults = context.read<VaultsCubit>();
    final app = context.read<AppCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final name = await showCreateVaultSheet(context);
    if (name == null) return;

    try {
      app.selectVault(await vaults.create(name));
    } on ArgumentError catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Couldn\'t create "$name": ${error.message}')),
      );
    }
  }

  Future<void> _link(BuildContext context) async {
    final vaults = context.read<VaultsCubit>();
    final app = context.read<AppCubit>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final vault = await vaults.link();
      if (vault != null) await app.selectVault(vault);
    } catch (e) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Couldn\'t open that folder')),
      );
    }
  }

  /// Opens [vault], unless it's a linked folder that can't be reached now.
  Future<void> _open(BuildContext context, Vault vault) async {
    final vaults = context.read<VaultsCubit>();
    final app = context.read<AppCubit>();
    final messenger = ScaffoldMessenger.of(context);
    if (await vaults.isAvailable(vault)) {
      await app.selectVault(vault);
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Can\'t open "${vault.name}". It may have been moved or deleted.',
        ),
        action: vault.isLinked
            ? SnackBarAction(
                label: 'Remove',
                onPressed: () => vaults.unlink(vault),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Text(
                "Manage vault",
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Expanded(
                child: BlocBuilder<VaultsCubit, List<Vault>?>(
                  builder: (context, vaults) => vaults == null
                      ? const Center(child: CircularProgressIndicator())
                      : VaultList(
                          vaults: vaults,
                          onSelected: (vault) => _open(context, vault),
                        ),
                ),
              ),
              AppButton(
                label: "Create New Vault",
                fullWidth: true,
                onPressed: () => _create(context),
              ),
              if (context.read<VaultsCubit>().canLink)
                AppButton(
                  label: "Open Folder",
                  icon: Icons.folder_open_outlined,
                  variant: AppButtonVariant.secondary,
                  fullWidth: true,
                  onPressed: () => _link(context),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
