import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/models/store.dart';
import 'package:tick/screens/store/store_list.dart';

// hard-coded until stores are loaded from storage
const _stores = [
  Store(id: 'personal', name: 'Personal'),
  Store(id: 'work', name: 'Work'),
  Store(id: 'recipes', name: 'Recipes'),
];

class StoreScreen extends StatelessWidget {
  const new({super.key});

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
                "Manage store",
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Expanded(
                child: StoreList(
                  stores: _stores,
                  onSelected: context.read<AppCubit>().selectStore,
                ),
              ),
              AppButton(
                label: "Create New Store",
                fullWidth: true,
                onPressed: () {
                  context.read<AppCubit>().selectStore(
                    const Store(id: '1', name: 'My Store'), // placeholder
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
