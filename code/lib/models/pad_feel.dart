/// How the command pad responds to resting and holding, for its two kinds
/// of cell: the [dot]s that make chains, and the system [button]s on the
/// bottom row (lists and settings). Passed whole to the pad.
class PadFeel {
  const PadFeel({this.dot = const DotFeel(), this.button = const ButtonFeel()});

  /// How command dots respond.
  final DotFeel dot;

  /// How system buttons respond.
  final ButtonFeel button;

  PadFeel copyWith({DotFeel? dot, ButtonFeel? button}) =>
      PadFeel(dot: dot ?? this.dot, button: button ?? this.button);

  /// Every duration brought within its range, each kept in order.
  PadFeel clamped() => PadFeel(dot: dot.clamped(), button: button.clamped());

  @override
  bool operator ==(Object other) =>
      other is PadFeel && other.dot == dot && other.button == button;

  @override
  int get hashCode => Object.hash(dot, button);

  @override
  String toString() => 'PadFeel($dot, $button)';
}

/// How a command dot responds. Resting on it for [select] adds it to the
/// chain. On the chain's last dot, holding for [layer] locks in the layer
/// after it (when the chain's command picks a target), and holding for
/// [edit] edits the command. Letting go triggers the chain: it runs the
/// command. Letting go takes no time, so it has no setting.
class DotFeel {
  const DotFeel({
    this.select = defaultSelect,
    this.layer = defaultLayer,
    this.edit = defaultEdit,
  });

  static const defaultSelect = Duration(milliseconds: 10);
  static const defaultLayer = Duration(milliseconds: 300);
  static const defaultEdit = Duration(milliseconds: 1000);

  /// The allowed range of each, in milliseconds.
  static const selectRange = (min: 0, max: 300);
  static const layerRange = (min: 100, max: 1500);
  static const editRange = (min: 300, max: 2000);

  /// [layer] always ends at least this long before [edit], so both can be
  /// reached.
  static const layerGap = Duration(milliseconds: 100);

  /// Short: rest on a dot this long to add it to the chain (or step back).
  final Duration select;

  /// Medium: hold on the last dot this long to lock in the next layer.
  final Duration layer;

  /// Long: hold on the last dot this long to edit the chain's command.
  final Duration edit;

  DotFeel copyWith({Duration? select, Duration? layer, Duration? edit}) =>
      DotFeel(
        select: select ?? this.select,
        layer: layer ?? this.layer,
        edit: edit ?? this.edit,
      );

  /// Each duration brought within its range, and [layer] before [edit].
  DotFeel clamped() {
    final edit = clampMs(this.edit, editRange);
    var layer = clampMs(this.layer, layerRange);
    if (layer > edit - layerGap) layer = edit - layerGap;
    return DotFeel(
      select: clampMs(select, selectRange),
      layer: layer,
      edit: edit,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DotFeel &&
      other.select == select &&
      other.layer == layer &&
      other.edit == edit;

  @override
  int get hashCode => Object.hash(select, layer, edit);

  @override
  String toString() => 'DotFeel(select: $select, layer: $layer, edit: $edit)';
}

/// How a system button (lists, settings) responds. Letting go on it after
/// resting for at least [quick] does its quick action; holding on it for
/// [hold] does its hold action straight away. Tapping it does its quick
/// action.
class ButtonFeel {
  const ButtonFeel({this.quick = defaultQuick, this.hold = defaultHold});

  static const defaultQuick = Duration(milliseconds: 30);
  static const defaultHold = Duration(milliseconds: 300);

  /// The allowed range of each, in milliseconds.
  static const quickRange = (min: 0, max: 300);
  static const holdRange = (min: 200, max: 1500);

  /// [quick] always ends at least this long before [hold], so both can be
  /// reached.
  static const quickGap = Duration(milliseconds: 100);

  /// Short: rest on a button at least this long for letting go to do its
  /// quick action. Letting go sooner does nothing, so passing over it with
  /// a flick doesn't count.
  final Duration quick;

  /// Medium: hold on a button this long to do its hold action.
  final Duration hold;

  ButtonFeel copyWith({Duration? quick, Duration? hold}) =>
      ButtonFeel(quick: quick ?? this.quick, hold: hold ?? this.hold);

  /// Each duration brought within its range, and [quick] before [hold].
  ButtonFeel clamped() {
    final hold = clampMs(this.hold, holdRange);
    var quick = clampMs(this.quick, quickRange);
    if (quick > hold - quickGap) quick = hold - quickGap;
    return ButtonFeel(quick: quick, hold: hold);
  }

  @override
  bool operator ==(Object other) =>
      other is ButtonFeel && other.quick == quick && other.hold == hold;

  @override
  int get hashCode => Object.hash(quick, hold);

  @override
  String toString() => 'ButtonFeel(quick: $quick, hold: $hold)';
}

/// [value] brought within [range], in whole milliseconds.
Duration clampMs(Duration value, ({int min, int max}) range) =>
    Duration(milliseconds: value.inMilliseconds.clamp(range.min, range.max));
