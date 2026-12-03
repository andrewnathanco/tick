import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/screens/home/home_screen.dart';
import 'package:tick/screens/vault/select_vault.dart';
import 'package:tick/theme/app_theme.dart';

class TickApp extends StatelessWidget {
  const TickApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tick',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // above the navigator, so every screen and sheet can reach the open
      // vault's repositories
      builder: (context, child) => _VaultScope(child: child!),
      home: BlocBuilder<AppCubit, AppState>(
        builder: (context, state) {
          final vault = state.vault;
          if (vault == null) return const VaultScreen();
          // a new key per vault gives each one a fresh home screen
          return HomeScreen(key: ValueKey(vault.id));
        },
      ),
    );
  }
}

/// Provides the open vault's [ListsRepository], recreated when the vault
/// changes.
class _VaultScope extends StatelessWidget {
  const _VaultScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final vault = context.select((AppCubit app) => app.state.vault);
    if (vault == null) return child;

    return RepositoryProvider(
      key: ValueKey(vault.id), // a new repository for each vault
      create: (context) =>
          ListsRepository(context.read<VaultsRepository>().filesOf(vault)),
      child: child,
    );
  }
}
