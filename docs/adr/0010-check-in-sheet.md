# 10. Check-in on one sheet

Date: 2026-11-27

## Status

Accepted.

## Context

The check-in took three full screens: State of Mind's seven steps, then HealthKit's 38 words with the ones fitting
the first answer up front and the rest behind More, then the person's own list of contexts, starting from HealthKit's
18 associations, which they could add to and edit. It was built to match Apple Health, but nothing is written there.
A check-in should take a few seconds, and a list that grows without limit can't fit on a sheet that doesn't scroll.

## Decision

- The check-in is one sheet over Home, sized to its content, and it doesn't scroll at standard text sizes. At the
  largest accessibility sizes it scrolls rather than cut words off.
- How it feels takes five levels, Awful to Great (`Pleasantness`), saved as they are.
- Each level offers six words of its own (`Feeling.words(for:)`), 24 in all. They're chosen so every tool can still
  be suggested. Picking another level clears the words and keeps the areas.
- "What's it about?" offers eight fixed areas, the same for everyone (`CheckInArea`): Work, Money, Health, Family,
  Partner, Friends, Sleep and News. They aren't options: nobody can add, hide or reword them. The specifics belong to a
  loop's triggers in the logger, which stay the person's own.
- After Done, the same sheet says it's checked in. An unpleasant check-in offers two tools, the one the words point to
  and then Breathe, or Get curious when the first is Breathe, with Not now in place of Done.
- The five level dots take five roles of their own, `levelAwfulFill` to `levelGreatFill`, the design's values, as
  shapes with no text on them (ADR 0005). No existing role matched, and Good and Great would otherwise share one color
  in dark mode.
- Done uses `PrimaryActionBar` in the `standard` style: gray while no level is picked, as the design draws it. The
  logger's Save keeps the `pinned` style it had, with a lighter shadow and the accent even while turned off.
  Turned off, Done's `textTertiary` on `surfaceSunken` is 4.66:1 in light and 5.28:1 in dark.
- The sheet keeps the design's gaps, 18 between its parts and 10 inside them, rather than ADR 0009's section spacing,
  which is for pages built as lists of sections.
- No one uses the app yet, so nothing is migrated. `OptionKind.context`, its starters and its Edit tab are removed.

## Departures from the design

- The sheet is the page's `background`, `#F7F6F3` / `#141413`, a shade off the design's `#FBFAF8` / `#1C1C1B`, and
  the chips, close button and Not now take `surfaceSunken`, a shade off the design's `#ECEAE6` / `#383734`. Two roles
  for one sheet aren't worth it, as ADR 0008 found for Home's tool tile.
- The tool rows use the app's lines for each tool, as the logger and Nice catch do; the design now shows the same.

## Consequences

- Insights' "What weighs on you, what lifts you" counts eight known areas, so there are no copies to merge and no
  deleted contexts to keep.
- A check-in can't be written to Apple Health as it stands: the levels, words and areas no longer follow State of
  Mind. Doing so later would need a mapping.
