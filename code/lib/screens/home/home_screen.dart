import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/app/vault_settings_cubit.dart';
import 'package:tick/data/lists_repository.dart';
import 'package:tick/models/list_options.dart';
import 'package:tick/screens/capture/capture_sheet.dart';
import 'package:tick/screens/commands/command_sheet.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';
import 'package:tick/screens/home/cubit/home_cubit.dart';
import 'package:tick/screens/home/widgets/command_pad.dart';
import 'package:tick/screens/list/cubit/list_cubit.dart';
import 'package:tick/screens/list/item_sheet.dart';
import 'package:tick/screens/list/task_list_view.dart';
import 'package:tick/screens/list_picker/list_picker_sheet.dart';
import 'package:tick/screens/list_picker/new_list_sheet.dart';
import 'package:tick/screens/search/search_sheet.dart';
import 'package:tick/screens/settings/settings_sheet.dart';

/// The list showing, with the command pad over it. What happens is up to
/// [HomeCubit]; this opens the sheets and shows the messages it asks for.
class HomeScreen extends StatelessWidget {
  const new({super.key, this.checkEvery = const Duration(seconds: 2)});

  /// How often to look for changes made to the showing list outside Tick
  /// (in Obsidian, or synced from another device), while Tick is in the
  /// foreground.
  final Duration checkEvery;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => HomeCubit(
      lists: context.read<ListsRepository>(),
      commands: context.read<CommandsCubit>(),
      settings: context.read<VaultSettingsCubit>(),
    ),
    child: _HomeView(checkEvery: checkEvery),
  );
}

class _HomeView extends StatefulWidget {
  const _HomeView({required this.checkEvery});

  final Duration checkEvery;

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  /// Space kept clear above the bottom for the pad's bottom row, under the
  /// list and messages.
  static const _padClearance = 160.0;

  late final _home = context.read<HomeCubit>();

  /// The showing list's cubit, swapped by [_follow] when another shows.
  late ListCubit _list = _open(_home.state.showing);

  /// Watching the list's file only while Tick is in the foreground.
  late final _lifecycle = AppLifecycleListener(
    onResume: () {
      _list.refresh(); // it may have changed while Tick was away
      _list.startWatching(widget.checkEvery);
    },
    onHide: () => _list.stopWatching(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // start listening
  }

  ListCubit _open(ListRef list) =>
      ListCubit(context.read<ListsRepository>(), list.path)
        ..load()
        ..startWatching(widget.checkEvery);

  /// Makes [_list] [list]'s cubit, if it isn't already.
  void _follow(ListRef list) {
    if (_list.path == list.path) return;
    final previous = _list;
    setState(() => _list = _open(list));
    // after this frame, once nothing is listening to it
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.close());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _list.close();
    super.dispose();
  }

  /// Carries out [effect]. It's marked handled first, so effects that come
  /// from what a sheet returns aren't lost.
  Future<void> _handle(HomeEffect effect) async {
    _home.effectHandled();
    final showing = _home.state.showing;
    switch (effect) {
      case ShowMessage(:final text):
        _showMessage(text);
      case OpenListPicker():
        final picked = await showListPicker(context, current: showing);
        if (picked != null) _home.show(picked);
      case OpenSettingsSheet():
        // settings can rename or delete the list showing: follow it (a
        // rename moves to it behind the open sheet)
        final change = await showSettingsSheet(
          context,
          list: showing,
          onRenamed: _home.show,
        );
        if (change != null) {
          _home.listDeleted(change);
        } else {
          // its settings may have changed (hide done, say)
          await _list.refresh();
        }
      case OpenSearchSheet():
        await _openSearch();
      case OpenNewList():
        final list = await showNewListSheet(context);
        if (list != null) _home.listCreated(list);
      case OpenCapture(:final list):
        await _capture(list);
      case OpenCommandSheet(:final command, :final chain):
        final saved = await showCommandSheet(
          context,
          command: command,
          chain: chain,
        );
        if (saved == null) return;
        command == null
            ? _home.commandCreated(saved)
            : _home.commandSaved(saved);
    }
  }

  /// Goes to the list picked, and for an item, opens its details there.
  Future<void> _openSearch() async {
    final pick = await showSearchSheet(context);
    if (!mounted || pick == null) return;
    _home.show(pick.list);
    _follow(pick.list); // now, for the item sheet
    if (pick.hit case final hit?) {
      await openItemDetails(
        context,
        list: _list,
        listName: pick.list.name,
        item: hit.item,
        messageBottom: _padClearance,
      );
    }
  }

  /// Quick capture into [list], staying on the list showing.
  Future<void> _capture(ListRef list) async {
    if (list.path == _list.path) {
      return showCaptureSheet(context, list: _list, listName: list.name);
    }
    final other = ListCubit(context.read<ListsRepository>(), list.path)..load();
    await showCaptureSheet(context, list: other, listName: list.name);
    await other.close();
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
    final commands = context.read<CommandsCubit>();
    final showing = context.select((HomeCubit home) => home.state.showing);

    return MultiBlocListener(
      listeners: [
        BlocListener<HomeCubit, HomeState>(
          listenWhen: (before, now) => before.showing != now.showing,
          listener: (_, state) => _follow(state.showing),
        ),
        BlocListener<HomeCubit, HomeState>(
          listenWhen: (_, now) => now.effect != null,
          listener: (_, state) => _handle(state.effect!),
        ),
        BlocListener<ListCubit, ListState>(
          bloc: _list,
          listenWhen: (before, now) => !before.gone && now.gone,
          listener: (_, _) => _home.showingGone(),
        ),
      ],
      child: BlocProvider.value(
        value: _list,
        child: Scaffold(
          body: SafeArea(
            child: CommandPad(
              onTap: () => showCaptureSheet(
                context,
                list: _list,
                listName: showing.name,
              ),
              onResult: _home.padResult,
              nextDots: commands.nextDots,
              layers: commands.layerAfter,
              holdDuration: feel.hold,
              layerDuration: feel.layer,
              closeDuration: feel.lockIn,
              openDuration: feel.open,
              completions: commands.completions,
              child: TaskListView(
                key: ValueKey(showing.path), // start each list at the top
                title: showing.name,
                defaultIcon: ListOptions.defaultIcon(showing),
                onTitleTap: _home.pickList,
                // keep the last items clear of the pad's bottom row
                padding: const EdgeInsets.only(bottom: _padClearance),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
