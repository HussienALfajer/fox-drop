# Phase 6: Core components

**Status:** the button family is approved by the owner (2026-12-07). The chip family is approved too (2026-12-07). The badges: the owner chose their shape (2026-12-07) and the family is rebuilt and checked; it waits for his last look. The other families of wave 1 (fields, stepper, cards, progress, basics) are built in Figma and wait for his approval. Nothing is in code yet.

The components live in [«Fox Drop · Components»](https://www.figma.com/design/vKMlX1o9BY9AF6Rc4AKvKT), one page per family; every value is bound to a variable of [`06-tokens.md`](06-tokens.md). This page holds only what the drawing cannot say: when each kind is used. A rule here describes a meaning, never a layout, and the owner changes it when a flow needs it.

## Buttons

Page «Button»: the four sets with the name of every variant above it, and the board «Buttons · dark» with the same variants in the dark theme.

### Shape and states, shared by all four

- **Shape:** `radius/sm` (12) on three corners and a square bottom end corner (`radius/none`; the bottom left in Arabic), at every size. The square corner is the family's signature (owner, 2026-12-07; it replaces the pill with a 3 px corner).
- **Pressed:** the round corners tighten to `radius/xs` (8), with no colour change. A kind without a fill shows a `bg/track` fill instead.
- **Focused:** a 2 px `border/selected` ring, 4 px outside the shape.
- **Disabled:** one look for every kind: a `bg/track` fill, a `text/secondary` label, no outline. A kind without a fill stays unfilled with a `text/secondary` label.
- **Loading:** three dots in the label's colour; the button keeps its width.
- **Icon inside a button:** its glyph takes the label's colour and its ember follows [`06-icons.md`](06-icons.md).
- **Touch:** a button smaller than 48 px still gets a 48 px touch area in code.

### Button

Sizes `lg` 52, `md` 44, `sm` 36. Six tones:

| Tone           | Look                              | Used for                                                                   |
| -------------- | --------------------------------- | -------------------------------------------------------------------------- |
| `primary`      | Orange fill, white label          | The one main action of a screen. Its label is 16 px bold at every size     |
| `secondary`    | Blue fill (ivory in dark)         | A strong action that is not the main one                                   |
| `outline`      | White fill, blue outline          | A neutral action beside a filled one, and the way back in a dialog         |
| `danger`       | White fill, red outline and label | A destructive action as it first appears in a screen                       |
| `danger-solid` | Red fill, white label             | Only the final confirmation of a destructive action, in a dialog           |
| `text`         | Label only, in `text/accent`      | A light action done in place: «إعادة إرسال الرمز», «تخطّي». Never the main |

A destructive action takes two steps: `danger` opens the question, `danger-solid` confirms it. A red fill never stands beside the orange one.

### Price button

The main action that carries an amount («إرسال الطلب»): the amount sits in its own light capsule, because white on orange is kept to bold labels of 16 px or larger. Height 56, full width. Tones `primary` and `secondary`.

### Icon button

Sizes `md` 40 and `sm` 32. Three tones:

| Tone      | Look                     | Used for                                               |
| --------- | ------------------------ | ------------------------------------------------------ |
| `brand`   | Orange fill, white icon  | The main action of a card: add an item                 |
| `surface` | White fill, thin outline | On the canvas, over a photo and on a coloured surface  |
| `ghost`   | No fill                  | A secondary action inside a card or a field: edit, bin |

### Link

**A link always goes somewhere; an action done in place is a button** (the `text` tone). Two kinds:

| Kind         | Look                                                 | Used for                                   |
| ------------ | ---------------------------------------------------- | ------------------------------------------ |
| `standalone` | Bold label in `text/accent`, with an optional arrow  | «عرض الكل», «تغيير», «نسيت كلمة المرور؟»   |
| `inline`     | The size of the text around it, underlined, `accent` | A link inside a sentence: «شروط الاستخدام» |

The underline sits 4 px below the baseline, 1.5 px thick, with no gaps, so that it clears the dots of the Arabic letters.

## Chips

Page «Chip»: the two sets with the name of every variant above it, and the board «Chips · dark».

**A chip chooses; it never runs an action** (that is a button). Its shape says its state (owner, 2026-12-07, from eight options): an unselected chip is a pill (`radius/full`), and the selected one takes the buttons' shape, `radius/sm` (12) with the square bottom end corner, on a `bg/selected` fill. So the selection reads by shape and by colour, and the whole system has one signature corner.

| Chip          | Size                   | Used for                                                                                           |
| ------------- | ---------------------- | -------------------------------------------------------------------------------------------------- |
| `Chip`        | `md` 36, `sm` 32       | A filter or a category in a row: «الكل», «مشاوي». An optional icon before the label                |
| `Option chip` | 44, a mark and a price | A choice inside an item: an add-on or a size. The mark fills with orange and a check when selected |

States, the same for both: **pressed** is a `bg/track` fill; **focused** is the buttons' ring; **disabled** is the buttons' look (`bg/track`, `text/secondary`, no outline). A chip keeps its width in every state, so a row never shifts. An icon inside a chip follows the buttons' rule.

## Badges

Page «Badge»: the five sets with the name of every variant above it, and the board «Badges · dark».

**A badge is read, never pressed.** So the square corner stays the sign of an action or of «you are here» (owner, 2026-12-07, from six options): the current step and the status strip take it, and every other badge is a pill or a circle.

| Badge          | Look                                                                                       | Used for                                                                                                    |
| -------------- | ------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------- |
| `Count badge`  | A circle, 24 or 20. Tones `brand`, `dark`, `light`                                         | A count on an icon or a tab. `light` only on a selected or a coloured surface                               |
| `Step badge`   | 40 or 28. The current step has the buttons' shape in orange; done and upcoming are circles | The steps of an order or of a task. A done step shows a check                                               |
| `Status badge` | A pill, 24, with a dot. `subtle` or `solid`; danger, warning, success, neutral             | The state of an order, a restaurant or a captain. `solid` only for the one state that needs action now      |
| `Tag`          | A pill, 28, with an optional icon. `outline` or `filled`                                   | A fact about an item: «توصيل 25 دقيقة». `filled` is an inset on a white card; `outline` goes on any surface |
| `Status strip` | Full width, the buttons' shape, with an icon and an optional action                        | A message about the whole screen or order. The success tone shows a check; the others the alert icon        |

A status always says its state in words: the colour and the dot only support them.

## Open

- White on orange at 11 to 14 px (2.79): the `brand` count and the small current step fall outside the accepted exception (bold labels of 16 px or larger). The owner decides.
- A selected chip has no pressed drawing of its own: in code it keeps its shape and fill while pressed.
- The inline link has no text style yet: a text style overrides the underline, so «Tokens» needs an underlined body style. It goes with the next publish of the library.
- `radius/drop` (3) stays in «Tokens» for the cards only; whether they take the square corner too is decided with that family.
- The usage rules of the other families are written here as each is approved.
