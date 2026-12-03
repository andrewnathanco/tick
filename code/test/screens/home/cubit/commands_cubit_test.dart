import 'package:flutter_test/flutter_test.dart';
import 'package:tick/models/command.dart';
import 'package:tick/screens/home/cubit/commands_cubit.dart';

void main() {
  group('CommandsCubit.find', () {
    const short = Command(id: 'short', name: 'Short', chain: [10, 7]);
    const long = Command(id: 'long', name: 'Long', chain: [10, 7, 4]);
    const other = Command(id: 'other', name: 'Other', chain: [11, 8]);

    late CommandsCubit cubit;
    setUp(() => cubit = CommandsCubit(const [short, long, other]));
    tearDown(() => cubit.close());

    test('finds the command with exactly that chain', () {
      expect(cubit.find([10, 7]), same(short));
      expect(cubit.find([10, 7, 4]), same(long));
      expect(cubit.find([11, 8]), same(other));
    });

    test('does not match a prefix of a longer chain', () {
      expect(cubit.find([10]), isNull);
    });

    test('does not match a chain longer than any command', () {
      expect(cubit.find([10, 7, 4, 1]), isNull);
    });

    test('does not match the same dots in another order', () {
      expect(cubit.find([7, 10]), isNull);
    });

    test('returns null for an empty chain', () {
      expect(cubit.find([]), isNull);
    });
  });

  test('starts with the sample commands by default', () {
    final cubit = CommandsCubit();
    expect(cubit.state, sampleCommands);
    cubit.close();
  });
}
