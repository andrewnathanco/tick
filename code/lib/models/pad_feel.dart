/// How the command pad responds to holding: how long to rest on a dot to
/// add it, on the last dot to lock in the next layer or to edit the chain's
/// command, and on lists or settings to open them.
class PadFeel {
  const PadFeel({
    this.hold = defaultHold,
    this.layer = defaultLayer,
    this.lockIn = defaultLockIn,
    this.open = defaultOpen,
  });

  static const defaultHold = Duration(milliseconds: 10);
  static const defaultLayer = Duration(milliseconds: 400);
  static const defaultLockIn = Duration(milliseconds: 1000);
  static const defaultOpen = Duration(milliseconds: 30);

  /// The allowed range of each, in milliseconds.
  static const holdRange = (min: 0, max: 300);
  static const layerRange = (min: 100, max: 1500);
  static const lockInRange = (min: 300, max: 2000);
  static const openRange = (min: 0, max: 500);

  /// [layer] always ends at least this long before [lockIn], so both can
  /// be reached.
  static const layerGap = Duration(milliseconds: 100);

  /// Rest on a dot this long to add it to the chain (or step back).
  final Duration hold;

  /// Hold on the last dot this long to lock in the next layer, when the
  /// chain's command picks something to act on (a list).
  final Duration layer;

  /// Hold on the last dot this long to edit the chain's command.
  final Duration lockIn;

  /// Hold on lists or settings this long to open it.
  final Duration open;

  PadFeel copyWith({
    Duration? hold,
    Duration? layer,
    Duration? lockIn,
    Duration? open,
  }) => PadFeel(
    hold: hold ?? this.hold,
    layer: layer ?? this.layer,
    lockIn: lockIn ?? this.lockIn,
    open: open ?? this.open,
  );

  /// Each duration brought within its range, and [layer] before [lockIn].
  PadFeel clamped() {
    final lockIn = _clamp(this.lockIn, lockInRange);
    var layer = _clamp(this.layer, layerRange);
    if (layer > lockIn - layerGap) layer = lockIn - layerGap;
    return PadFeel(
      hold: _clamp(hold, holdRange),
      layer: layer,
      lockIn: lockIn,
      open: _clamp(open, openRange),
    );
  }

  static Duration _clamp(Duration value, ({int min, int max}) range) =>
      Duration(milliseconds: value.inMilliseconds.clamp(range.min, range.max));

  @override
  bool operator ==(Object other) =>
      other is PadFeel &&
      other.hold == hold &&
      other.layer == layer &&
      other.lockIn == lockIn &&
      other.open == open;

  @override
  int get hashCode => Object.hash(hold, layer, lockIn, open);

  @override
  String toString() =>
      'PadFeel(hold: $hold, layer: $layer, lockIn: $lockIn, open: $open)';
}
