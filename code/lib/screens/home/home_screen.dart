import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/home/widgets/command_pad.dart';
import 'package:tick/screens/settings/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CommandPad(
          onTap: () {},
          onSettings: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
        ),
      ),
    );
  }
}
