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

    expect(find.text('10 ms'), findsOneWidget);
    expect(find.text('1000 ms'), findsOneWidget);
    expect(find.text('30 ms'), findsOneWidget);
  });

  testWidgets('dragging a slider saves the new timing', (tester) async {
    await openSheet(tester);
    // the lock-in slider, all the way to the right
    await tester.drag(find.byType(Slider).at(1), const Offset(800, 0));
    await tester.pumpAndSettle();

    expect(device.state.lockIn, const Duration(milliseconds: 2000));
    expect(saved.saved?.lockIn, const Duration(milliseconds: 2000));
    expect(find.text('2000 ms'), findsOneWidget);
  });

  testWidgets('resets to the defaults', (tester) async {
    await openSheet(tester, const PadFeel(hold: Duration(milliseconds: 200)));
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
