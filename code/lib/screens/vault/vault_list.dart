import 'package:material_ui/material_ui.dart';
import 'package:tick/models/vault.dart';

class VaultList extends StatelessWidget {
  const VaultList({super.key, required this.vaults, required this.onSelected});

  final List<Vault> vaults;
  final ValueChanged<Vault> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: vaults.length,
      itemBuilder: (context, index) {
        final vault = vaults[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            vault.isLinked
                ? Icons.folder_shared_outlined
                : Icons.folder_outlined,
          ),
          title: Text(vault.name),
          subtitle: vault.isLinked ? const Text('Linked folder') : null,
          trailing: const Icon(Icons.chevron_right),
          onTap: () => onSelected(vault),
        );
      },
    );
  }
}
