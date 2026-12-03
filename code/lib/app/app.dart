import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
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
