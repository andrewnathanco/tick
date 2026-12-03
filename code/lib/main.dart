import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/store/select_store.dart';
import 'package:tick/theme/app_theme.dart';

void main() {
  runApp(const TickApp());
}

class TickApp extends StatelessWidget {
  const TickApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tick',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: StoreScreen(),
    );
  }
}
