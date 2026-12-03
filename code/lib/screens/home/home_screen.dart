import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/widgets/command_pad.dart';
import 'package:tick/screens/home/widgets/pad_result.dart';
import 'package:tick/screens/settings/settings_sheet.dart';

class HomeScreen extends StatefulWidget {
  const new({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // created here so each vault (each HomeScreen) gets its own commands
  final _commands = CommandsCubit();

  @override
  void dispose() {
    _commands.close();
    super.dispose();
  }

  void _onResult(PadResult result) {
    switch (result) {
      case OpenSettings():
        showSettingsSheet(context);
      case OpenSearch():
        break; // search isn't built yet
      case LockedIn(:final chain):
        final command = _commands.find(chain);
        _showMessage(
          command == null
              ? 'No command for this chain'
              : 'Ran: ${command.name}', // nothing actually runs yet
        );
      case Cancelled():
        break;
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          // above the pad's bottom row, so it doesn't cover the button
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 160),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _commands,
      child: Scaffold(
        body: SafeArea(
          child: CommandPad(
            onTap: () {},
            onResult: _onResult,
            nextDots: _commands.nextDots,
          ),
        ),
      ),
    );
  }
}
