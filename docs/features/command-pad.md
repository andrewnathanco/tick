# Command pad (Built)

The main button sits at the bottom of the home screen.

- **Tap** it to add an item to the list showing (quick capture).
- **Drag** it to show a 3 × 5 grid. The top four rows are 12 dots; the
  bottom row is the lists button, the button's home (X), and settings.
- A **chain** is a path of dots. Rest on a dot to add it; go back over the
  previous dot to step back.
- **Letting go** runs the chain's [command](commands.md), or offers to make
  one if it has none.
- **Holding** on the last dot opens its command to edit instead, or the new
  command sheet with that chain if it has none. On the chain recorder,
  holding records the chain, the same as letting go.
- When a chain is one dot from a command, that dot shows the command's
  symbol (emoji or icon).
- Dragging onto **lists** or **settings** and holding, or tapping them,
  opens the list picker or settings. Letting go on X cancels.

## Layers (Built)

A command can **pick a target** (for now, a list) instead of doing
something straight away. Holding on its last dot then locks in a **layer**
showing what can be done to the target.

- **One ring, two stops.** Holding on the last dot fills the edit ring. A
  mark on the ring shows where the layer locks in, when the chain's
  command picks a target. Passing the mark locks in the layer, with a
  buzz. Holding on to the end of the ring still edits the command.
- In the layer, the chain is fixed. The layer's dots show their actions
  (icon and name); every other dot fades. **Rest on an action to pick
  it**, and let go to run it. Picking another replaces it.
- **Letting go without picking** runs the target's default, which opens
  a list. So does letting go before the layer locks in.
- Going back to the X cancels everything, layers included.

The pad itself only knows dots: it reports the chain and the dot picked in
each layer (`PadPath`). What a path means is worked out from the commands
(`CommandsCubit.layerAfter` and `actionFor`). See
[Commands](commands.md#targets-and-their-actions).

How long each hold takes (add a dot, show actions, hold to edit, open) is the
**pad feel**,
set in the app settings. It's saved per device, not per vault, since it
depends on the hand and the phone. The app settings say so under the
Command pad section.

Search had the lists button's place; it needs a new way in (Open).
