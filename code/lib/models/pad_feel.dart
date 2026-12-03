/// How the command pad responds to holding: how long to rest on a dot to
/// add it, on the last dot to lock the chain in, and on search or settings
/// to open them.
class PadFeel {
  const PadFeel({
    this.hold = defaultHold,
    this.lockIn = defaultLockIn,
    this.open = defaultOpen,
  });

  static const defaultHold = Duration(milliseconds: 10);
  static const defaultLockIn = Duration(milliseconds: 1000);
  static const defaultOpen = Duration(milliseconds: 30);

  /// The allowed range of each, in milliseconds.
  static const holdRange = (min: 0, max: 300);
  static const lockInRange = (min: 300, max: 2000);
  static const openRange = (min: 0, max: 500);

  /// Rest on a dot this long to add it to the chain (or step back).
  final Duration hold;

  /// Hold on the last dot this long to lock the chain in.
  final Duration lockIn;

  /// Hold on search or settings this long to open it.
  final Duration open;

  PadFeel copyWith({Duration? hold, Duration? lockIn, Duration? open}) =>
      PadFeel(
        hold: hold ?? this.hold,
        lockIn: lockIn ?? this.lockIn,
        open: open ?? this.open,
      );

  /// Each duration brought within its range.
  PadFeel clamped() => PadFeel(
    hold: _clamp(hold, holdRange),
    lockIn: _clamp(lockIn, lockInRange),
    open: _clamp(open, openRange),
  );

  static Duration _clamp(Duration value, ({int min, int max}) range) =>
      Duration(milliseconds: value.inMilliseconds.clamp(range.min, range.max));

  @override
  bool operator ==(Object other) =>
      other is PadFeel &&
      other.hold == hold &&
      other.lockIn == lockIn &&
      other.open == open;

  @override
  int get hashCode => Object.hash(hold, lockIn, open);

  @override
  String toString() => 'PadFeel(hold: $hold, lockIn: $lockIn, open: $open)';
}
