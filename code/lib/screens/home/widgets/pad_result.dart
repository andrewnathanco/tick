import 'package:tick/screens/home/widgets/pad_layer.dart';
import 'package:tick/screens/home/widgets/pad_layout.dart';

export 'package:tick/screens/home/widgets/pad_layout.dart'
    show SystemButton, ButtonPress;

/// What happened on the command pad.
sealed class PadResult {
  const PadResult();
}

/// A system button was pressed: quickly (let go on, or tapped) or held.
/// What that does is up to whoever gets it, as with a chain.
class ButtonPressed extends PadResult {
  const ButtonPressed(this.button, this.press);

  final SystemButton button;
  final ButtonPress press;

  @override
  bool operator ==(Object other) =>
      other is ButtonPressed && other.button == button && other.press == press;

  @override
  int get hashCode => Object.hash(button, press);

  @override
  String toString() => 'ButtonPressed(${button.name}, ${press.name})';
}

/// Opens search. Nothing on the pad sends it for now: search is waiting
/// for a new place.
class OpenSearch extends PadResult {
  const OpenSearch();
}

/// The chain was held on its last dot: edit its command, or make one for
/// it if it has none.
class EditCommand extends PadResult {
  const EditCommand(this.chain);

  final List<int> chain;
}

/// A chain was let go of: run its command, or offer to make one. With
/// [picks], the chain's command picked a target and a layer was locked in
/// after it: [picks] is the dot picked in each layer (see [PadPath]).
class LockedIn extends PadResult {
  const LockedIn(this.chain, {this.picks = const []});

  final List<int> chain;
  final List<int> picks;

  PadPath get path => (chain: chain, picks: picks);
}
