# 9. Section spacing

Date: 2026-11-26

## Status

Accepted.

## Context

The design canvas spaces a screen's blocks 16pt apart, and the app copied that everywhere: between two sections and
between two cards of the same section alike. With nothing grouped, Home in particular read as one long, crowded list.
The other pages had drifted to their own gaps, from 18 to 24, for the same job.

## Decision

`Theme.Spacing` holds three gaps, pinned in `ThemeSpacingTests`:

- `section`, 28: between a page's sections. On Home: the greeting, the Log banner, "For you today", "Quick tools" and
  the week line. A card that stands alone, with its title inside it, is a section of its own, so Insights' cards, a
  trigger's page and the tool finish screen space their cards 28 apart.
- `item`, 12: between the cards or tiles inside one section, such as the check-in row and the lesson card under
  "For you today", Quick tools' tiles, and the tools offered under a heading. Also between parts that make one block,
  such as Insights' title and its Loops | Check-ins switch, or Home's Settings button and greeting when they stack at
  the largest text sizes.
- `heading`, 8: between a section's heading and its first card, and between a card and a note about it.

It applies to every page built as a list of sections: Home, Learn, Insights and a trigger's page, Edit options, the
logger and its "Nothing yet" step, Nice catch and the tool finish screen. The check-in's finish was one until it moved
into the check-in sheet (ADR 0010).

It does not apply to:

- the inside of a card, which keeps its own padding and gaps;
- a question step, in the logger or the check-in, where the question and its choices are one unit;
- full-screen compositions, built around one drawing or animation: a tool's run, onboarding, the lock screen and the
  lesson reader;
- Settings, which is a system list with the system's spacing;
- the check-in sheet, a compact sheet sized to its content, which keeps the design's tighter gaps (ADR 0010).

## Consequences

- Home is about 40pt taller; the other pages a little taller too.
- The canvas still shows 16; it is the source for colors and type, and this ADR for spacing.
- A new page built as a list of sections takes these three values rather than its own.
