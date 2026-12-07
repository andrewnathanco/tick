import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/components/sized_tab_view.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/settings/app_settings/app_settings.dart';
import 'package:tick/screens/settings/list_settings/list_settings.dart';
import 'package:tick/screens/settings/settings_tab.dart';

export 'package:tick/screens/settings/list_settings/list_settings.dart'
    show ListChange;
export 'package:tick/screens/settings/settings_tab.dart';

/// Opens settings in a bottom sheet, on [tab]. [list] is the list showing,
/// for the list's tab. Renaming the list calls [onRenamed] straight away,
/// leaving settings open; deleting it closes settings with a [ListChange].
Future<ListChange?> showSettingsSheet(
  BuildContext context, {
  required ListRef list,
  ValueChanged<ListRef>? onRenamed,
  SettingsTab tab = SettingsTab.list,
}) => showAppSheet<ListChange>(
  context,
  title: 'Settings',
  padding: EdgeInsets.zero, // the tab bar spans the sheet
  child: SettingsSheet(list: list, onRenamed: onRenamed, tab: tab),
);

/// The body of the settings sheet: a tab for each [SettingsTab].
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.list,
    this.onRenamed,
    this.tab = SettingsTab.list,
  });

  /// The list settings opened for.
  final ListRef list;

  /// Called when the list is renamed, with its new name.
  final ValueChanged<ListRef>? onRenamed;

  /// The tab it opens on.
  final SettingsTab tab;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(
    length: SettingsTab.values.length,
    initialIndex: widget.tab.index,
    vsync: this,
  );

  /// The list, under its latest name.
  late ListRef _list = widget.list;

  void _renamed(ListRef list) {
    setState(() => _list = list);
    widget.onRenamed?.call(list);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  static const _tabPadding = EdgeInsets.fromLTRB(16, 0, 16, 24);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          controller: _tabs,
          tabs: [for (final tab in SettingsTab.values) Tab(text: tab.label)],
        ),
        // swipeable, and only as tall as the tab showing
        SizedTabView(
          controller: _tabs,
          children: [
            for (final tab in SettingsTab.values)
              Padding(padding: _tabPadding, child: _body(tab)),
          ],
        ),
      ],
    );
  }

  Widget _body(SettingsTab tab) => switch (tab) {
    SettingsTab.list => ListSettings(list: _list, onRenamed: _renamed),
    SettingsTab.app => const AppSettings(),
  };
}
