import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/app/vault_layout_cubit.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/commands_repository.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/data/vault_layout.dart';
import 'package:tick/data/vault_settings_repository.dart';
import 'package:tick/data/vaults_repository.dart';
import 'package:tick/models/vault.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/home_screen.dart';
import 'package:tick/screens/vault/select_vault.dart';
import 'package:tick/screens/vault/vault_update_screen.dart';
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
          // its layout is checked, and upgraded if need be, before anything
          // else in it is read
          if (!context.watch<VaultLayoutCubit>().state.isReady) {
            return VaultUpdateScreen(vaultName: vault.name);
          }
          // wait for the vault's settings, to open on its default list
          return BlocBuilder<VaultSettingsCubit, VaultSettings?>(
            builder: (context, settings) => settings == null
                ? const Scaffold()
                // a new key per vault gives each one a fresh home screen
                : HomeScreen(key: ValueKey(vault.id)),
          );
        },
      ),
    );
  }
}

/// Provides the open vault's [ListsRepository], [VaultLayoutCubit],
/// [VaultSettingsCubit] and [CommandsCubit], recreated when another vault
/// opens. Settings and commands load once the layout is ready.
///
/// After the vault is closed they stay until the next one opens: sheets that
/// use them (like settings, where "Switch vault" is) are still animating
/// away for a moment and would fail to find them.
class _VaultScope extends StatefulWidget {
  const _VaultScope({required this.child});

  final Widget child;

  @override
  State<_VaultScope> createState() => _VaultScopeState();
}

class _VaultScopeState extends State<_VaultScope> {
  /// The open vault, or the last one opened.
  Vault? _vault;

  @override
  Widget build(BuildContext context) {
    final open = context.select((AppCubit app) => app.state.vault);
    if (open != null) _vault = open;
    final vault = _vault;
    if (vault == null) return widget.child; // none opened yet

    final files = context.read<VaultsRepository>().filesOf(vault);
    return MultiBlocProvider(
      key: ValueKey(vault.id), // new ones for each vault
      providers: [
        RepositoryProvider(create: (_) => ListsRepository(files)),
        BlocProvider(
          create: (_) => VaultLayoutCubit(VaultLayout(files))..check(),
        ),
        // loaded once the layout is ready
        BlocProvider(
          create: (_) => VaultSettingsCubit(VaultSettingsRepository(files)),
        ),
        BlocProvider(create: (_) => CommandsCubit(CommandsRepository(files))),
      ],
      child: BlocListener<VaultLayoutCubit, VaultOpeningState>(
        listenWhen: (before, now) => !before.isReady && now.isReady,
        listener: (context, _) {
          context.read<VaultSettingsCubit>().load();
          context.read<CommandsCubit>().load();
        },
        child: _ReloadOnResume(child: widget.child),
      ),
    );
  }
}

/// Reloads the open vault's commands and settings when the app comes back
/// to the foreground: another device may have changed them. (The list
/// showing reloads itself, on the home screen.)
class _ReloadOnResume extends StatefulWidget {
  const _ReloadOnResume({required this.child});

  final Widget child;

  @override
  State<_ReloadOnResume> createState() => _ReloadOnResumeState();
}

class _ReloadOnResumeState extends State<_ReloadOnResume> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // not before the layout's ready: it may be about to change
        if (!context.read<VaultLayoutCubit>().state.isReady) return;
        context.read<VaultSettingsCubit>().load();
        context.read<CommandsCubit>().load();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
