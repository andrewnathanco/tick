import 'package:flutter_test/flutter_test.dart';
import 'package:tick/models/pad_feel.dart';

void main() {
  const ms = Duration.new;

  test('showing actions always ends before editing', () {
    final feel = const PadFeel(
      layer: Duration(milliseconds: 1500),
      lockIn: Duration(milliseconds: 800),
    ).clamped();
    expect(feel.layer, ms(milliseconds: 700));
    expect(feel.lockIn, ms(milliseconds: 800));
  });

  test('keeps the layer hold within its range', () {
    expect(
      const PadFeel(layer: Duration(milliseconds: 10)).clamped().layer,
      ms(milliseconds: 100),
    );
  });

  test('the defaults are already in range', () {
    expect(const PadFeel().clamped(), const PadFeel());
  });
}
