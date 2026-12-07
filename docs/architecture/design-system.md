# Design system

How Tick's look is put together, so colors can be changed in one place
and custom themes can come later.

## Colors (Built)

**Every color on screen comes from a color role**, read with
`Theme.of(context).colorScheme.<role>`. No screen uses a fixed color.
Sheet and widget styles that need a color take it from the theme (for
example `bottomSheetTheme` in `AppTheme`), never from a color looked up
when they open: a looked-up color doesn't change when the theme does.

The roles are Material 3's. `ColorRole` (`lib/theme/tick_palette.dart`)
lists the ones Tick uses, which are the ones a palette can set:

| Role | Shown as | Used for |
| --- | --- | --- |
| `primary` | Primary | Buttons, switches, selected things, icons |
| `onPrimary` | On primary | Text and icons on primary |
| `primaryContainer` | Primary container | Selected symbols, soft highlights |
| `onPrimaryContainer` | On primary container | Text on primary container |
| `surface` | Background | Screens and sheets |
| `onSurface` | Text | Text and icons |
| `onSurfaceVariant` | Secondary text | Hints, captions, quieter icons |
| `surfaceContainerLow` | Low container | Sheets |
| `surfaceContainer` | Container | Grouped settings |
| `surfaceContainerHighest` | High container | Pad dots, fields |
| `outline` | Outline | Borders and dividers |
| `error` | Error | Errors and deleting |
| `onError` | On error | Text on error |

**Adding a role:** add it to `ColorRole` (with its label and where it's
used) before a screen uses it, so it can be set in settings.

## Palettes (Built)

A `TickPalette` is a **seed** (the accent) plus any roles **set by hand**,
separately for light and dark. Every role not set by hand is worked out
from the seed with Material's color system (`ColorScheme.fromSeed`).
`AppTheme.build(palette, brightness)` turns a palette into the app's
theme. Text styles and shapes live there too, and don't change with the
colors.

Saved in the vault's `.tick/app.json`, so a vault's colors follow it
between devices:

```json
{
  "theme": {
    "seed": "#673AB7",
    "light": {"primary": "#3D5AFE"},
    "dark": {"surface": "#101014"}
  }
}
```

- Colors are `#RRGGBB`. Anything not understood is left at its default.
- Tick's own palette (seed `#673AB7`, nothing set by hand) is saved by
  taking `theme` out of the file.

## Light and dark (Built)

Light, dark, or follow the system, set **per device** in Tick's device
settings (`"themeMode"`), like pad feel: the same vault can be dark on one
phone and light on another.

## How it's wired

- `ThemeModeCubit` (device) sets `MaterialApp.themeMode`. It's loaded
  before the app starts.
- `PaletteCubit` (vault) loads with the vault's other settings. Its
  palette is laid over every screen and sheet, in the mode showing. Before
  a vault is open (the vault picker), Tick's own palette shows.
- Settings → App → Appearance has the light, dark and system switch, and
  **Colors**:
  - the accent;
  - each role for the mode showing, set by hex or a swatch, or worked out
    from the accent again;
  - "Back to Tick's colors" to reset.

  Changes apply straight away, open sheets included.

## Planned

- **Custom themes**: palettes saved as named themes, picked or shared.
  `TickPalette`'s JSON is meant to become a theme file's contents.
- Type, spacing and shape scales, defined in `AppTheme` the same way.
