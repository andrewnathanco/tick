import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/chain_cubit.dart';
import 'package:tick/screens/home/widgets/command_grid.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

void main() {
  const note = Command(
    id: 'note',
    name: 'Note',
    chain: [10, 7],
    symbol: EmojiSymbol('📝'),
  );
  const cart = Command(
    id: 'cart',
    name: 'Cart',
    chain: [10, 6],
    symbol: IconSymbol('cart'),
  );

  const single = Command(
    id: 'single',
    name: 'Single',
    chain: [9],
    symbol: EmojiSymbol('⭐'),
  );

  Future<ChainCubit> showGrid(WidgetTester tester) async {
    final chain = ChainCubit();
    addTearDown(chain.close);
    final button = ValueNotifier(Offset.zero);
    addTearDown(button.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: chain,
          child: CommandGrid(
            layout: PadLayout(const Size(400, 700)),
            onSettings: () {},
            revealed: true,
            holdProgress: kAlwaysDismissedAnimation,
            closeProgress: kAlwaysDismissedAnimation,
            openProgress: kAlwaysDismissedAnimation,
            button: button,
            completions: (chain) => {
              if (chain.isEmpty) 9: single,
              if (chain.length == 1 && chain.first == 10) ...{7: note, 6: cart},
            },
            onPickList: () {},
          ),
        ),
      ),
    );
    return chain;
  }

  testWidgets('shows one-dot commands before a chain starts', (tester) async {
    await showGrid(tester);

    expect(find.text('⭐'), findsOneWidget);
    expect(find.text('📝'), findsNothing);
    expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing);
  });

  testWidgets('dots one away from a command show its symbol', (tester) async {
    final chain = await showGrid(tester);
    chain
      ..enter(10)
      ..register(10);
    await tester.pumpAndSettle();

    expect(find.text('📝'), findsOneWidget);
    expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
  });

  testWidgets('symbols go back to dots when the chain moves on', (
    tester,
  ) async {
    final chain = await showGrid(tester);
    chain
      ..enter(10)
      ..register(10);
    await tester.pumpAndSettle();
    chain
      ..enter(7)
      ..register(7);
    await tester.pumpAndSettle();

    expect(find.text('📝'), findsNothing);
    expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing);
  });
}
