import 'package:material_ui/material_ui.dart';
import 'package:tick/models/store.dart';

class StoreList extends StatelessWidget {
  const StoreList({super.key, required this.stores, required this.onSelected});

  final List<Store> stores;
  final ValueChanged<Store> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: stores.length,
      itemBuilder: (context, index) {
        final store = stores[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.folder_outlined),
          title: Text(store.name),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => onSelected(store),
        );
      },
    );
  }
}
