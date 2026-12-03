import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_button.dart';

class StoreScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                "Manage store",
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              AppButton(
                label: "Create New Store",
                onPressed: () {},
                fullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
