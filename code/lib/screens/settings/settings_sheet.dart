import 'package:material_ui/material_ui.dart';
import 'package:tick/components/app_sheet.dart';
import 'package:tick/components/sized_tab_view.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/screens/settings/app_settings/app_settings.dart';
import 'package:tick/screens/settings/list_settings/list_settings.dart';

export 'package:tick/screens/settings/list_settings/list_settings.dart'
    show ListChange;

/// Opens settings in a bottom sheet, on the tab for [list] (the list
/// showing). Renaming the list calls [onRenamed] straight away, leaving
/// settings open; deleting it closes settings with a [ListChange].
Future<ListChange?> showSettingsSheet(
  BuildContext context, {
  required ListRef list,
  ValueChanged<ListRef>? onRenamed,
}) => showAppSheet<ListChange>(
  context,
  title: 'Settings',
  padding: EdgeInsets.zero, // the tab bar spans the sheet
  child: SettingsSheet(list: list, onRenamed: onRenamed),
);

/// The body of the settings sheet: a tab for [list]'s settings and one for
/// the whole app.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, required this.list, this.onRenamed});

  /// The list settings opened for.
  final ListRef list;

  /// Called when the list is renamed, with its new name.
  final ValueChanged<ListRef>? onRenamed;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);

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
          tabs: [
            const Tab(text: 'List'),
            const Tab(text: 'App'),
          ],
        ),
        // swipeable, and only as tall as the tab showing
        SizedTabView(
          controller: _tabs,
          children: [
            Padding(
              padding: _tabPadding,
              child: ListSettings(list: _list, onRenamed: _renamed),
            ),
            const Padding(padding: _tabPadding, child: AppSettings()),
          ],
        ),
      ],
    );
  }
}
