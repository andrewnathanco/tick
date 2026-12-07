import 'package:material_ui/material_ui.dart';

/// Where the pad got to: the [chain] of dots drawn on the first layer, then
/// the dot picked in each layer locked in after it, in order.
///
/// The pad only knows dots. What a path means (a command, a list and what
/// to do to it) is worked out by whoever gave the pad its layers.
typedef PadPath = ({List<int> chain, List<int> picks});

/// A dot to pick in a layer after the first: what it shows.
typedef PadChoice = ({IconData icon, String label});

/// The choices in the layer after [path], by dot, or null if [path] can't
/// be locked in (it doesn't pick anything to act on).
typedef PadLayers = Map<int, PadChoice>? Function(PadPath path);
