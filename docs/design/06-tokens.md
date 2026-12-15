# Phase 6: Tokens and core components

**Status:** part one, the variables, approved by the owner on 2026-12-07, open to change when a flow needs it. Part two, the core components, is built in Figma: every family of wave 1 is approved by the owner (2026-12-07; [`06-components.md`](06-components.md)); nothing is in code yet (Figma first, then code).

The variables were extracted from the approved pilot screens of phase 5 ([`05-direction.md`](05-direction.md)), never predicted. The screens are flat drawings without auto layout, so the spacing was derived from their geometry. A drawn value was adjusted where it was a near-duplicate; no role and no drawn colour was changed.

## Figma

| File                                                                           | Holds                                                                                                                                                                                        |
| ------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [«Fox Drop · Tokens»](https://www.figma.com/design/LCy5hh5ij5U7tRqkfbOXRz)     | The four variable collections, the 21 text styles and the page «Tokens · specimen» (colour, type, scales, contrast, changes). A team library                                                 |
| [«Fox Drop · Components»](https://www.figma.com/design/vKMlX1o9BY9AF6Rc4AKvKT) | The core components of wave 1, one page per family, and the page «Showcase» in light and dark. Every value is bound to a variable of «Tokens». A team library, first published on 2026-12-07 |

## Collections

| Collection | Count | Holds                                                                                                                                         |
| ---------- | ----- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| `Palette`  | 33    | The raw colours. Hidden from the pickers: a design never uses one directly                                                                    |
| `Color`    | 33    | The roles, with a Light and a Dark mode, each an alias of a `Palette` colour                                                                  |
| `Scale`    | 35    | `space` 0, 2, 4, 6, 8, 12, 16, 20, 24, 32; `radius`; `stroke` thin 1, medium 1.5, thick 2; `size` 6, 8, 16, 20 to 56 in steps, 64, 96 and 108 |
| `Type`     | 30    | `font/family/base`, three weights (Medium 500, Bold 700, Black 900), 13 sizes and their line heights (1.3 × the size, rounded)                |

Each variable carries its code name for the web (`var(--color-bg-canvas)`), Android and iOS (camelCase).

### Palette

Brand: ivory `#FFFAED`, orange `#FF6E31`, blue `#03428E`, white `#FFFFFF`, black `#0E0E0E`. Neutrals: grey 900 `#1C1C1C`, grey 800 `#262626`, grey 700 `#363636`, sand 100 `#F6EFE1`, sand 200 `#EADFC9`, sand 300 `#E0D2B4`, sand 500 `#B8B2A6`, slate 500 `#5B6B8C`. Status, four steps each (50, the main step, 300, 950): red `#FDECEA` `#C4281C` `#FF8088` `#3A1216`; amber `#FFF1D0` `#9A5B00` `#F2B441` `#33250A`; green `#E5F4EA` `#1E7B3C` `#5CC98A` `#0F2A1A`. Meal times, the top of the time-of-day section (100 light, 900 dark): yellow `#FFEDB0` `#3A2E10`; peach `#FFDDBF` `#3D2617`; ember `#FFC09C` `#46200F`; sky `#C9D9F6` `#15233A` (owner, 2026-12-10).

### Colour roles

| Role (`color/…`)                                             | Light                         | Dark                          |
| ------------------------------------------------------------ | ----------------------------- | ----------------------------- |
| `bg/canvas`, `bg/inset`                                      | ivory                         | black                         |
| `bg/surface`                                                 | white                         | grey 900                      |
| `bg/brand`, `icon/brand`                                     | orange                        | orange                        |
| `bg/selected`, `border/selected`                             | blue                          | ivory                         |
| `bg/on-selected`, `text/on-selected`                         | white                         | black                         |
| `bg/track`                                                   | sand 200                      | grey 700                      |
| `bg/danger`                                                  | red 600                       | red 600                       |
| `bg/danger-subtle`, `bg/warning-subtle`, `bg/success-subtle` | red 50, amber 50, green 50    | red 950, amber 950, green 950 |
| `bg/neutral-subtle` (a neutral status ground, 2026-12-15)    | sand 100                      | grey 800                      |
| `text/primary`                                               | blue                          | ivory                         |
| `text/secondary`, `border/strong`, `icon/default`            | slate 500                     | sand 500                      |
| `text/accent`, `border/accent`                               | blue                          | orange                        |
| `text/on-brand`, `text/on-danger`                            | white                         | white                         |
| `text/danger`, `border/danger`                               | red 600                       | red 300                       |
| `text/warning`, `text/success`                               | amber 700, green 700          | amber 300, green 300          |
| `border/default`                                             | sand 300                      | grey 700                      |
| `border/divider`                                             | sand 200                      | grey 700                      |
| `bg/meal-breakfast`, `-lunch`, `-dinner`, `-night`           | yellow, peach, ember, sky 100 | yellow, peach, ember, sky 900 |

One role is a boolean, not a colour: `color/is-dark`, false in Light and true in Dark. It shows or hides a picture drawn for one mode, such as the dark missing-photo placeholder inside `Thumb`, where a colour cannot switch it (owner, 2026-12-09).

The dark status values (the 300 and 950 steps) were not drawn in phase 5: Claude proposed them and the owner approved them on 2026-12-07.

### Radius and the box shape

`radius/none` 0, `radius/xs` 8, `radius/sm` 12, `radius/md` 16, `radius/lg` 24, `radius/full` 9999.

The pilot screens draw a drop shape: three round corners and a small radius on the fourth, **the bottom end corner** (the bottom left in Arabic; owner, 2026-12-07). In the components that fourth corner became fully square (`radius/none`; owner, 2026-12-07): every box carries it (buttons, fields, the stepper, cards, the status strip, the selected chip, the current step), and every pill stays round ([`06-components.md`](06-components.md)). The small radius, `radius/drop` 3, and the unused role `bg/success` were removed after the phase 6 audit (2026-12-07).

Sizes are one scale: `size/6` the status dot and the small loading dots, `size/8` bar thickness and the middle loading dot, `size/16` the small icon and the meter's fill, `size/20` the web icon and the card ember, 24 to 56 the controls, the icons and the small and middle thumbs, `size/96` the large thumb and `size/108` the extra large thumb, the photo of the item row. Only drawing details stay raw: the text carets (2 × 20 and 3 × 40, radius 1) and the fox heads' colours.

### Type

One family variable, `font/family/base`, feeds every text style, so the switch from the stand-in Noto Sans Arabic to CoFo Sans Pro Arabic is one value, changed in the Figma desktop app (the connector cannot load the font). CoFo Sans Pro Arabic has no SemiBold, so the system has three weights only.

| Group     | Weight | Sizes              | Use                                            |
| --------- | ------ | ------------------ | ---------------------------------------------- |
| `numeral` | Black  | 60, 48, 40, 32, 28 | Prices, totals, times, counts                  |
| `heading` | Black  | 24, 20, 18, 16, 14 | Screen and card titles, the amount on a button |
| `title`   | Bold   | 18, 16, 14         | Names, button labels, values typed in a field  |
| `label`   | Bold   | 13, 12, 11         | Chips, badges, captions, links                 |
| `body`    | Medium | 14, 13, 12, 11     | Descriptions, placeholders, helper text        |

`body/md-underline` is `body/md` with an underline (offset 4, thickness 1.5, no skip-ink): the inline link inside a sentence.

## What was merged

- **Font sizes:** 10→11, 15→16, 17→18, 22→24, 26→28, 30→32. The drawn SemiBold became Bold and the drawn Regular became Medium.
- **Radii:** 14→12, 18→16, 22→24; 5, 6, 7 and 10→8; every half-height radius→`radius/full`.
- **Strokes:** 3→2.
- **Spaces:** 10→8 or 12, 14→12 or 16.
- **Sizes:** 22→24, 26→28, 30→32, 34→36, 58→56, 10→8.

Left out on purpose: the map placeholder colours, the sizes of frames and bars, shadows and opacity (none is drawn).

## Contrast (WCAG 2, measured)

| Pair                                 | Ratio      | Decision                                                                                                                                                                                                                                                    |
| ------------------------------------ | ---------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| White text on orange                 | 2.79       | The accepted exception, kept to bold labels at 16 or larger and to a number of one or two digits in a count or a step badge (owner, 2026-12-07); it also covers a white icon on an orange fill (owner, 2026-12-07). An amount sits in its own light capsule |
| Orange shape on ivory, on white      | 2.68, 2.79 | Below 3 for a non-text shape. The orange always carries a label or an icon; it never stands alone as the only cue. The loading drop is the one exception: the brand mark of a wait (owner, 2026-12-12)                                                      |
| Orange on the meter track            | 2.11       | Does not arise: the meter's fill is `bg/selected` and its only mark is the fox's head (2026-12-09). A late timer's red fill covers its whole track, so the pair does not arise there either; against the dark canvas the red bar measures 3.37              |
| Card and field outlines, both themes | 1.4 to 1.6 | Decorative: the surface's fill separates it. Selection and focus use `border/selected` at 2 px                                                                                                                                                              |
| Red beside orange                    | 2.05       | A late state always says so in words and digits                                                                                                                                                                                                             |

These are the pairs that fail; every measured pair is on the specimen page.

## Core components, wave 1

Built in «Fox Drop · Components», with full creative freedom given by the owner (2026-12-07): the pilot flow is a reference, not a constraint. Families: buttons (button, price button, icon button, link), chips (chip, option chip), badges (count, step, status, tag, status strip), fields (search, text, amount), the quantity stepper, the card, the number card, progress (meter, timer bar, step bar; later the stage bar replaced the step bar and the loading indicator joined, 2026-12-09) and basics (divider, thumb, avatar), on the 18 icons of [`06-icons.md`](06-icons.md). Every family is approved (owner, 2026-12-07); their rules are in [`06-components.md`](06-components.md).

## Open

- The icons have their own page: [`06-icons.md`](06-icons.md) (Solar Linear with the ember; owner, 2026-12-07).
- States were not drawn in phase 5: pressed, focused, disabled, loading and error are Claude's proposals inside the components. Those of the buttons are approved ([`06-components.md`](06-components.md)).
- Elevation and motion have no tokens yet; no approved screen uses them.
