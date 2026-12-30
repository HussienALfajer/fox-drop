# The icons

The icons of the apps, brought back by the owner on 2026-12-25: a line icon in the text's colour, with one short piece of its outline in the brand orange, the ember («الجمرة»). They are drawn in code in [`icons.dart`](../../packages/core_ui/lib/src/icons.dart) (`FoxGlyph`, `FoxIcon`).

## How an icon looks

- **Source:** Solar, the Linear style, by 480 Design, under CC BY 4.0. The licence asks for its name: «حول التطبيق» shows it before the app is released ([backlog](../backlog.md)). An icon is never mixed in from another set. `refresh` is drawn here, on the same grid.
- **Grid:** a square of 24 units. Round ends, round corners, no fill but the star's and the favourite's heart.
- **Line:** 1.5 on the screen at every size (the owner's decision): the shape is scaled, the line is not.
- **Sizes:** `FoxSize.icon` (24) alone, `FoxSize.iconSm` (18) beside a text.
- **Never mirrored** in right to left: an arrow names its side, and the screen picks it.

## The ember

- **On things only:** search, heart, clock, pin, bag, phone, alert, trash, edit, scooter, calendar, home, orders, user, bell, locate, stars, work, family, cash, ticket. `shop` and `gift` stand only beside a text, at 18, so they have none. A mark (check, close, plus, minus, the chevrons, the arrow, refresh) is too small a shape for two colours.
- **One, at the upper right of the shape** when it can be, over an outline and never over the inner detail.
- **Cut or joined.** A long outline is cut: the ember is about 10 units long, with a gap of about 3.1 units between the lines' middles on each side. A short one keeps its shape, and the ember is one whole part of it: the lid of the trash, the end of the pencil, the scooter's wheel, the head of the user, the clapper of the bell.
- **It is `action`, by day and by night, and nothing else:** it never takes the colour of a state. It is a decoration, 2.79:1 on white; the rest of the icon says what it is.

**The star of a rating** is a filled shape, all of it in the ember's colour, at 18 too (owner, 2026-12-27). So is the heart of a favourite (`heartFull`), as in the approved home of the same day.

**One colour, the gaps closed,** in these places:

- at 18, beside a text;
- everywhere in the captain app and in the admin panel;
- on an orange or a red ground, and in the colour of a state (`alert` beside an error);
- in a disabled button.

`FoxIcon` does the first by itself; the caller passes `ember: false` for the others.

## Adding an icon

1. It joins with the first screen that needs it. Take the shape from Solar Linear and write it as absolute `M`, `L`, `C` and `Z` commands.
2. Decide: thing or mark. For a thing, cut the ember out of the outline as above and write three pieces: the line, `ember`, and `gap`, the two short curves that close the cut.
3. Run `flutter test --update-goldens test/icons_test.dart` in `packages/core_ui` and look at both pictures at 18 and 24.
