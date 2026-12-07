import 'package:flutter_test/flutter_test.dart';
import 'package:tick/models/pad_feel.dart';

void main() {
  const ms = Duration.new;

  group('command dots', () {
    test('showing actions always ends before editing', () {
      final dot = const DotFeel(
        layer: Duration(milliseconds: 1500),
        edit: Duration(milliseconds: 800),
      ).clamped();
      expect(dot.layer, ms(milliseconds: 700));
      expect(dot.edit, ms(milliseconds: 800));
    });

    test('keeps the layer hold within its range', () {
      expect(
        const DotFeel(layer: Duration(milliseconds: 10)).clamped().layer,
        ms(milliseconds: 100),
      );
    });
  });

  group('system buttons', () {
    test('a quick press always ends before the hold', () {
      final button = const ButtonFeel(
        quick: Duration(milliseconds: 300),
        hold: Duration(milliseconds: 250),
      ).clamped();
      expect(button.quick, ms(milliseconds: 150));
      expect(button.hold, ms(milliseconds: 250));
    });

    test('keeps the hold within its range', () {
      expect(
        const ButtonFeel(hold: Duration(milliseconds: 5000)).clamped().hold,
        ms(milliseconds: 1500),
      );
    });
  });

  test('clamps both kinds together', () {
    final feel = const PadFeel(
      dot: DotFeel(select: Duration(milliseconds: 999)),
      button: ButtonFeel(quick: Duration(milliseconds: -1)),
    ).clamped();
    expect(feel.dot.select, ms(milliseconds: 300));
    expect(feel.button.quick, Duration.zero);
  });

  test('the defaults are already in range', () {
    expect(const PadFeel().clamped(), const PadFeel());
  });
}
