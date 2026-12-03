import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/app_cubit.dart';
import 'package:tick/components/app_button.dart';
import 'package:tick/data/stores_repository.dart';
import 'package:tick/models/store.dart';
import 'package:tick/screens/store/create_store_sheet.dart';
import 'package:tick/screens/store/cubit/stores_cubit.dart';
import 'package:tick/screens/store/store_list.dart';

class StoreScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          StoresCubit(context.read<StoresRepository>())..load(),
      child: const _StoreView(),
    );
  }
}

class _StoreView extends StatelessWidget {
  const _StoreView();

  Future<void> _create(BuildContext context) async {
    final stores = context.read<StoresCubit>();
    final app = context.read<AppCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final name = await showCreateStoreSheet(context);
    if (name == null) return;

    try {
      app.selectStore(await stores.create(name));
    } on ArgumentError catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Couldn\'t create "$name": ${error.message}')),
      );
    }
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
                "Manage store",
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Expanded(
                child: BlocBuilder<StoresCubit, List<Store>?>(
                  builder: (context, stores) => stores == null
                      ? const Center(child: CircularProgressIndicator())
                      : StoreList(
                          stores: stores,
                          onSelected: context.read<AppCubit>().selectStore,
                        ),
                ),
              ),
              AppButton(
                label: "Create New Store",
                fullWidth: true,
                onPressed: () => _create(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
