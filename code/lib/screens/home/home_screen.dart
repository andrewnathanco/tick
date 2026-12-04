import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/models/command.dart';
import 'package:tick/models/item_filter.dart';
import 'package:tick/screens/capture/capture_sheet.dart';
import 'package:tick/screens/commands/command_sheet.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/widgets/command_pad.dart';
import 'package:tick/screens/home/widgets/pad_result.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';
import 'package:tick/screens/list/item_sheet.dart';
import 'package:tick/screens/list/task_list_view.dart';
import 'package:tick/screens/list_picker/list_picker_sheet.dart';
import 'package:tick/screens/list_picker/new_list_sheet.dart';
import 'package:tick/screens/search/search_sheet.dart';
import 'package:tick/screens/settings/settings_sheet.dart';

class HomeScreen extends StatefulWidget {
  const new({super.key, this.checkEvery = const Duration(seconds: 2)});

  /// How often to look for changes made to the showing list outside Tick
  /// (in Obsidian, or synced from another device), while Tick is in the
  /// foreground.
  final Duration checkEvery;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Space kept clear above the bottom for the pad's bottom row, under the
  /// list and messages.
  static const _padClearance = 160.0;

  late final _commands = context.read<CommandsCubit>();

  /// Starts on the vault's default list (loaded before this screen).
  late ListRef _current =
      context.read<VaultSettingsCubit>().state?.defaultList ?? ListRef.inbox;

  /// The list showing. Quick capture adds to it.
  late ListCubit _list = _open(_current);

  ListCubit _open(ListRef list) =>
      ListCubit(context.read<ListsRepository>(), list.path)..load();

  /// The list file may have changed outside Tick (in Obsidian, or on
  /// another device) while the app was away.
  late final AppLifecycleListener _lifecycle;

  /// Looks for outside changes every [HomeScreen.checkEvery], while Tick
  /// is in the foreground.
  Timer? _checking;

  /// The showing list's file's modified time when last checked, and which
  /// list that was for.
  ({String path, DateTime? modified})? _seen;

  /// Whether a check is under way, so slow ones (iCloud) don't pile up.
  bool _busyChecking = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _reload();
        _startChecking();
      },
      onHide: _stopChecking,
    );
    _startChecking();
  }

  void _startChecking() {
    _checking?.cancel();
    _checking = Timer.periodic(widget.checkEvery, (_) => _check());
  }

  void _stopChecking() {
    _checking?.cancel();
    _checking = null;
  }

  /// Reloads the list if its file changed since the last check. (Tick's own
  /// saves count too; reloading after them changes nothing.)
  Future<void> _check() async {
    if (_busyChecking) return;
    _busyChecking = true;
    try {
      final path = _current.path;
      final modified = await context.read<ListsRepository>().modified(path);
      if (!mounted || path != _current.path) return;
      final seen = _seen;
      _seen = (path: path, modified: modified);
      // the first look at a list only notes the time
      if (seen != null && seen.path == path && seen.modified != modified) {
        await _reload();
      }
    } catch (_) {
      // can't tell (say, the folder is unavailable): try again next time
    } finally {
      _busyChecking = false;
    }
  }

  /// Shows the list as it is now, or, if it was deleted outside Tick, moves
  /// to the default list (or the Inbox) rather than sit on an empty list
  /// that capture would quietly recreate.
  Future<void> _reload() async {
    final lists = context.read<ListsRepository>();
    final current = _current;
    final exists = await lists.hasList(current.path);
    if (!mounted || current != _current) return; // moved on meanwhile

    if (exists) {
      await _list.load();
      return;
    }

    var fallback =
        context.read<VaultSettingsCubit>().state?.defaultList ?? ListRef.inbox;
    // the default may be the list that went
    if (fallback == current || !await lists.hasList(fallback.path)) {
      fallback = ListRef.inbox;
    }
    if (!mounted || current != _current) return;
    _show(fallback);
    _showMessage('"${current.name}" was deleted');
  }

  Future<void> _pickList() async {
    final picked = await showListPicker(context, current: _current);
    if (mounted && picked != null) _show(picked);
  }

  /// Goes to the list picked, and for an item, opens its details there.
  Future<void> _openSearch() async {
    final pick = await showSearchSheet(context);
    if (!mounted || pick == null) return;
    _show(pick.list);
    if (pick.hit case final hit?) {
      await openItemDetails(
        context,
        list: _list,
        listName: pick.list.name,
        index: hit.index,
        item: hit.item,
        messageBottom: _padClearance,
      );
    }
  }

  /// Settings can rename or delete the list showing; follow it. A rename
  /// switches to the renamed list behind the open sheet.
  Future<void> _openSettings() async {
    final change = await showSettingsSheet(
      context,
      list: _current,
      onRenamed: (list) {
        if (mounted) _show(list);
      },
    );
    if (!mounted || change == null) return;
    _show(change.show);
    _showMessage(change.message);
  }

  Future<void> _run(Command command) async {
    switch (command.action) {
      case null:
        // saved before actions existed: open it to choose one
        final saved = await showCommandSheet(context, command: command);
        if (mounted && saved != null) _showMessage('Saved "${saved.name}"');
      case OpenListAction(:final listPath):
        final list = await _existing(listPath);
        if (list != null) _show(list);
      case AddToListAction(:final listPath):
        final list = await _existing(listPath);
        if (list != null) await _addTo(list);
      case CreateListAction():
        final list = await showNewListSheet(context);
        if (!mounted || list == null) return;
        _show(list);
        _showMessage('Created "${list.name}"');
    }
  }

  /// The list at [path], or null (with a message) if it was deleted outside
  /// Tick, e.g. in Obsidian. Deleting a list in Tick deletes its commands.
  Future<ListRef?> _existing(String path) async {
    final list = ListRef.fromPath(path);
    if (await context.read<ListsRepository>().hasList(path)) return list;
    if (mounted) _showMessage('"${list.name}" no longer exists');
    return null;
  }

  /// Quick capture into [list], staying on the list showing.
  Future<void> _addTo(ListRef list) async {
    if (!mounted) return;
    if (list == _current) {
      return showCaptureSheet(context, list: _list, listName: list.name);
    }
    final other = _open(list);
    await showCaptureSheet(context, list: other, listName: list.name);
    await other.close();
  }

  /// A chain with no command yet: offer to make one.
  Future<void> _createCommand(List<int> chain) async {
    final created = await showCommandSheet(context, chain: chain);
    if (mounted && created != null) {
      _showMessage('Created "${created.name}"');
    }
  }

  void _show(ListRef list) {
    if (list == _current) return;
    final previous = _list;
    setState(() {
      _current = list;
      _list = _open(list);
    });
    // after this frame, once nothing is listening to it
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.close());
  }

  @override
  void dispose() {
    _stopChecking();
    _lifecycle.dispose();
    _list.close();
    super.dispose();
  }

  void _onResult(PadResult result) {
    switch (result) {
      case OpenSettings():
        _openSettings();
      case OpenPickList():
        _pickList();
      case OpenSearch():
        _openSearch();
      case LockedIn(:final chain):
        final command = _commands.find(chain);
        if (command == null) {
          _createCommand(chain);
        } else {
          _run(command);
        }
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
          margin: const EdgeInsets.fromLTRB(16, 0, 16, _padClearance),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final feel = context.watch<DeviceSettingsCubit>().state;

    return MultiBlocProvider(
      providers: [BlocProvider.value(value: _list)],
      child: Scaffold(
        body: SafeArea(
          child: CommandPad(
            onTap: () =>
                showCaptureSheet(context, list: _list, listName: _current.name),
            onResult: _onResult,
            nextDots: _commands.nextDots,
            holdDuration: feel.hold,
            closeDuration: feel.lockIn,
            openDuration: feel.open,
            completions: _commands.completions,
            child: TaskListView(
              key: ValueKey(_current.path), // start each list at the top
              title: _current.name,
              onTitleTap: _pickList,
              filter: context.select(
                (VaultSettingsCubit settings) =>
                    settings.state?.filterFor(_current) ?? ItemFilter.all,
              ),
              // keep the last items clear of the pad's bottom row
              padding: EdgeInsets.only(bottom: _padClearance),
            ),
          ),
        ),
      ),
    );
  }
}
