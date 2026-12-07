import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/app/device_settings_cubit.dart';
import 'package:tick/models/pad_feel.dart';
import 'package:tick/screens/commands/record_chain_screen.dart';
import 'package:tick/screens/settings/app_settings/pad_feel_sheet.dart';

import '../../../helpers/fake_device_settings.dart';

void main() {
  late FakeDeviceSettingsRepository saved;
  late DeviceSettingsCubit device;

  Future<void> openSheet(WidgetTester tester, [PadFeel? feel]) async {
    saved = FakeDeviceSettingsRepository();
    device = DeviceSettingsCubit(saved, feel ?? const PadFeel());
    addTearDown(device.close);

    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider.value(
        value: device,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showPadFeelSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows each timing', (tester) async {
    await openSheet(tester);

    expect(find.text('Command dots'), findsOneWidget);
    expect(find.text('Lists and settings buttons'), findsOneWidget);
    expect(find.text('10 ms'), findsOneWidget); // select
    expect(find.text('400 ms'), findsOneWidget); // layer
    expect(find.text('1000 ms'), findsOneWidget); // edit
    expect(find.text('30 ms'), findsOneWidget); // quick press
    expect(find.text('500 ms'), findsOneWidget); // hold
  });

  testWidgets('dragging a slider saves the new timing', (tester) async {
    await openSheet(tester);
    // the edit slider, all the way to the right
    await tester.drag(find.byType(Slider).at(2), const Offset(800, 0));
    await tester.pumpAndSettle();

    expect(device.state.dot.edit, const Duration(milliseconds: 2000));
    expect(saved.saved?.dot.edit, const Duration(milliseconds: 2000));
    expect(find.text('2000 ms'), findsOneWidget);
  });

  testWidgets('showing a list\'s actions stays shorter than editing', (
    tester,
  ) async {
    await openSheet(tester);
    // the actions slider, all the way to the right (1500 ms), past the
    // default edit hold (1000 ms)
    await tester.drag(find.byType(Slider).at(1), const Offset(800, 0));
    await tester.pumpAndSettle();

    expect(device.state.dot.layer, const Duration(milliseconds: 900));
    expect(saved.saved?.dot.layer, const Duration(milliseconds: 900));
    expect(find.text('900 ms'), findsOneWidget);
  });

  testWidgets('a button\'s hold is saved apart from the dots', (tester) async {
    await openSheet(tester);
    // the button hold slider, all the way to the right
    await tester.drag(find.byType(Slider).at(4), const Offset(800, 0));
    await tester.pumpAndSettle();

    expect(device.state.button.hold, const Duration(milliseconds: 1500));
    expect(saved.saved?.button.hold, const Duration(milliseconds: 1500));
    expect(device.state.dot, const DotFeel()); // untouched
  });

  testWidgets('resets to the defaults', (tester) async {
    await openSheet(
      tester,
      const PadFeel(dot: DotFeel(select: Duration(milliseconds: 200))),
    );
    await tester.tap(find.text('Reset to defaults'));
    await tester.pumpAndSettle();

    expect(device.state, const PadFeel());
    expect(saved.saved, const PadFeel());
  });

  testWidgets('Try it opens a practice pad', (tester) async {
    await openSheet(tester);
    await tester.tap(find.text('Try it'));
    await tester.pumpAndSettle();

    expect(find.byType(RecordChainScreen), findsOneWidget);
    expect(find.text('Try the pad'), findsOneWidget);
  });
}
