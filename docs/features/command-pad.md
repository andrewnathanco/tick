# Command pad (Built)

The main button sits at the bottom of the home screen.

- **Tap** it to add an item to the list showing (quick capture).
- **Drag** it to show a 3 × 5 grid. The top four rows are 12 **command
  dots**. The bottom row is two **system buttons**, lists and settings,
  with the button's home (X) between them.
- A **chain** is a path of dots. Rest on a dot to add it; go back over the
  previous dot to step back.
- **Letting go** runs the chain's [command](commands.md), or offers to make
  one if it has none.
- **Holding** on the last dot opens its command to edit instead, or the new
  command sheet with that chain if it has none. On the chain recorder,
  holding records the chain, the same as letting go.
- When a chain is one dot from a command, that dot shows the command's
  symbol (emoji or icon).
- Letting go on X cancels.

## Two kinds of cell (Built)

Command dots and system buttons work on different principles.

| | Short | Medium | Long | Let go |
| --- | --- | --- | --- | --- |
| **Command dot** | Select: add it to the chain | Layer: show the target's actions | Edit the command | Trigger: run the command |
| **System button** | Quick: arms the button | Hold: its hold action, straight away | | Its quick action, once armed |

- **System buttons** are never part of a chain, and reaching one drops
  the chain. Each has a quick action (let go on it after the short rest,
  or tap it) and a hold action (stay on it for the medium hold; its ring
  fills, then it acts without waiting to let go). Letting go before the
  short rest does nothing, so flicking past one doesn't count.
  - **Lists**: quick and hold both open the list picker, for now.
  - **Settings**: quick opens the list's settings; hold opens the App tab.
- The pad only reports which button and how it was pressed
  (`ButtonPressed(button, press)`). What that does is up to the home
  screen (`HomeCubit`), the same way chains are worked out from the
  commands.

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

How long each rest and hold takes is the **pad feel**
(`PadFeel`), set in the app settings in two sections:

- **Command dots** (`DotFeel`): select (default 10 ms), layer (400 ms)
  and edit (1000 ms). The layer always ends at least 100 ms before edit.
- **Lists and settings buttons** (`ButtonFeel`): quick (30 ms) and hold
  (500 ms). Quick always ends at least 100 ms before hold.

The pad takes the whole `PadFeel` as one value. It's saved per device,
not per vault, since it depends on the hand and the phone, in the device
settings under `"pad"` as `"dot"` and `"button"` sections. The app
settings say so under the Command pad section.

Search had the lists button's place; it needs a new way in (Open).
