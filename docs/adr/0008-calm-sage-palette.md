# 8. Calm sage palette

Date: 2026-11-26

## Status

Accepted. Replaces the color values set by ADR 0001, 0004, 0005 and 0007, and adds two roles; their other roles, and
the rules in ADR 0006, still stand.

## Context

The design canvas moved from a bright blue accent with saturated green, amber, red and violet to a calmer palette, to
sit with the redesigned app icon: one muted green accent for buttons, links and the selected tab; a soft tinted
banner; muted data colors, with clay for worse, ochre for in-between and sage for better; and check-ins running from
dusty mauve to ochre. The neutrals did not change. Home's Quick tools lost their per-tool colors and became gray.

## Decision

- Every accent and hue role takes the canvas's new value in light and dark, pinned in `ThemeColorTests`. Each role
  keeps its job: `accent*` is now sage, `green*` a lighter sage, `amber*` ochre, `red*` clay and `violet*` mauve.
- Two roles are added:
  - `accentOnTint`, `#24352B` / `#E6EEE8`, for text on `accentTint`. Home's Log banner is now that soft tint with
    this text and a solid `accentFill` button, as on the canvas, rather than a solid accent block.
  - `violetFill`, `#7E7596` / `#9C93B5`, the canvas's mauve for shapes: the check-in's unpleasant side, the course's
    progress, and Learn's ticks. `violetStrong` stays for violet text and icons.
- `amberFill` gets a dark value of its own, `#CDAE7A`, as the canvas draws it, so ADR 0005's "one color in both
  appearances" now holds for `greenFill` only.
- `accentFill` stays one value in both appearances, now `#5B7B67`. The canvas's dark accent, `#5F826C`, gives small
  white text 4.29:1; the light one gives 4.69:1 (ADR 0006).
- `accentPressed` is `#A9C7B4` in dark, the canvas's ink for the logger's chips, rather than its link hover.
- The tab bar, and the links and controls under it, take `accentText`, the canvas's color for the selected tab.
- The check-in's pleasant side on Insights takes `amberStrong`, the deeper ochre the canvas draws there.
- Home's lesson card is drawn in the accent, as the rest of Home is on the canvas: its day line in `textTertiary`,
  its button in `accentFill` and its progress in `accent`. Learn's "Up next" card keeps the course's mauve. Its button
  and Learn's ticks are `violetFill` with `background` as their ink, as the mauve is light in dark mode, where white
  would be 2.89:1 (ADR 0006). The lesson reader's finish tick is `accentFill`, as on the canvas.
- `ToolBadge` takes a `style`, `.hue` or `.neutral`. Home's Quick tools use `.neutral`: a gray symbol on
  `surfaceSunken`.
- The lesson drawings move to the same palette. Each old color in `Scripts/lesson-art/art.py` maps to exactly one new
  one, matched against the canvas's illustration boards. In dark mode the panels take the new dark tints and the hues
  keep their light values, as on the canvas's dark lesson reader, except `V`, `S` and `VS`, which still lighten.
- The lesson panel tint `blue` is renamed `accent`, after the role it draws with, and `art.py`'s blue constants
  `B, BT, BL, BS, BM` are renamed `S, ST, SL, SS, SM` (sage).

## Departures from the canvas

- Nice catch's tick stays on `greenStrong`. The canvas draws it on `#7FA38B`, where neither white (2.79:1) nor the
  page's color (2.59:1) reaches the 3:1 an icon needs in light mode.
- The canvas's "Nothing yet, I'm in it now" board draws Note it and Be kind on gray tiles, Be kind in mauve. Every
  other board gives each tool its own hue outside Home, so the app keeps the tools' hues there too.
- Home's tool tile uses `surfaceSunken`, `#F2F0EC` / `#2E2D2B`, a shade off the canvas's `#EFEDE8` / `#2C2B29`,
  rather than a new role for one tile.

## Consequences

- Every text and icon pair measured passes WCAG 2: `accentOnTint` on `accentTint` is over 10:1 in both appearances,
  `OnTint` text on its tint is at least 6:1, and `background` on dark `greenStrong` is 8.35:1.
- White on `accent` in dark mode is 4.29:1, up from 3.65:1, so the large button labels that ADR 0006 left on `accent`
  pass with more room.
- `redStrong` on the page is 4.19:1 in light, so it stays for icons and large text, and small clay text takes
  `redOnTint` (ADR 0006).
