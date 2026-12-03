import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/screens/home/home_screen.dart';
import 'package:tick/screens/store/select_store.dart';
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
          final store = state.store;
          if (store == null) return const StoreScreen();
          // a new key per store gives each one a fresh home screen
          return HomeScreen(key: ValueKey(store.id));
        },
      ),
    );
  }
}
