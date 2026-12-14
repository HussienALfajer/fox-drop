# Phase 6: Core components

**Status:** every family of wave 1 is approved by the owner (2026-12-07): buttons, chips, badges, fields, the quantity stepper, cards, progress and basics. In code, in Flutter (`packages/core_ui`): the button family (slice DS.4, 2026-12-08) and the basics, badges, cards, chips, quantity stepper and fields (slice DS.6, 2026-12-08); progress follows when the owner calls it final, and the web components after.

The components live in [«Fox Drop · Components»](https://www.figma.com/design/vKMlX1o9BY9AF6Rc4AKvKT), one page per family; every value is bound to a variable of [`06-tokens.md`](06-tokens.md); only drawing details stay raw: the text carets (2 × 20 and 3 × 40, radius 1) and the fox heads' colours. Every set lists its variant options in one order: sizes from small to large, then the states `default`, `pressed`, `focused`, `disabled`, then the set's own (`selected`, `filled`, `error`, `min`, `max`).

The first full run of the Figma lint (`scripts/figma/lint.js`, 2026-12-07) is zero outside its allowlist on both files. All but two of its fixes changed nothing that is seen: bindings of sizes and strokes, stale fallback colours, layer names, dead hidden layers, and descriptions that now say the meaning only. Two changed what is seen, by the owner's delegation (2026-12-07; [`rules.md`](rules.md)): a label on a `bg/track` ground is `text/primary`, and the price button's amount capsule hugs its amount. The library was published again after them, and every component is listed in [`registry.json`](registry.json).

The phase 6 audit (2026-12-07) was fixed in both files: stale descriptions rewritten, raw values bound, outlines drawn inside the layout box so a button keeps its width in every state, and the points below. This page holds only what the drawing cannot say: when each kind is used. A rule here describes a meaning, never a layout, and the owner changes it when a flow needs it.

## Text

Page «Text» (owner, 2026-12-12): the sets `Heading`, `Title`, `Label`, `Body` and `Numeral` with the name of every variant above it, the board «Text · dark», and the board «Text · in use» with its dark copy, which shows every on-colour tone on its own tile, a long title that wraps, a name cut to one line with an ellipsis, a price in «ل.س» and a long description.

One set per family of text styles of [`06-tokens.md`](06-tokens.md); `Size` is the style's step, `Tone` its colour role, and `Text` the words. The text sits at the start (right) and hugs its words; where it sits in a frame that sets its width it wraps, or ends in an ellipsis when that instance is set to one line.

| Set       | Weight | Sizes         | Tones                                                                           | Used for                                    |
| --------- | ------ | ------------- | ------------------------------------------------------------------------------- | ------------------------------------------- |
| `Heading` | Black  | `xs` to `xl`  | `primary`, `accent`, `on-selected`, `on-brand` (from `sm`)                      | The title of a section, a sheet or a screen |
| `Title`   | Bold   | `sm` to `lg`  | `primary`, `secondary`, `accent`, `danger`, `on-selected`, `on-brand` (`md` up) | The name of a thing: a restaurant, a dish   |
| `Label`   | Bold   | `sm` to `lg`  | `primary`, `secondary`, `accent`, `success`, `warning`, `danger`, `on-selected` | A short fact: a time, a fee, a count        |
| `Body`    | Medium | `xs` to `lg`  | `primary`, `secondary`, `success`, `warning`, `danger`, `on-selected`           | A sentence or a description                 |
| `Numeral` | Black  | `sm` to `2xl` | `primary`, `accent`, `on-selected`, `on-brand`                                  | A figure read at a glance: a price, a total |

- **No text of its own in a block:** every text a block shows is one of these instances, so a style or a colour is never set by hand (`rules.md`, owner, 2026-12-12).
- **White on orange from 16 up:** `on-brand` is offered only where the text is bold and 16 px or larger (`rules.md`, "Contrast").
- The underlined body style is not a text component: an underlined line is the `Link`.

## Buttons

Page «Button»: seven sets, `Button`, `Outline button`, `Text button`, `Price button`, `Icon button`, `Link` and `Countdown button`, with the name of every variant above it; beside the first three, a board of each with its icon shown in every size and state, the `light` tone over a photo; and the board «Buttons · dark» with all of them in the dark theme.

### Shape and states, shared by every button

- **Shape:** `radius/sm` (12) on three corners and a square bottom end corner (`radius/none`; the bottom left in Arabic), at every size. The square corner is the family's signature (owner, 2026-12-07; it replaces the pill with a 3 px corner).
- **Pressed:** the round corners tighten to `radius/xs` (8), with no colour change. A kind without a fill shows a `bg/track` fill instead, and its label takes `text/primary` there: the same blue in light, ivory instead of orange in dark, where orange on the track is under 4.5.
- **Focused:** a 2 px `border/selected` ring, 4 px outside the shape. A link's ring sits 4 px outside its label.
- **Disabled:** one look for every kind: a `bg/track` fill, a `text/secondary` label, no outline. A kind without a fill stays unfilled with a `text/secondary` label.
- **Loading:** the `Loading indicator` (the drop) in place of the label, in the label's colour; the button keeps its width.
- **Icon inside a button:** its glyph takes the label's colour and its ember follows [`06-icons.md`](06-icons.md).
- **Touch:** a button smaller than 48 px still gets a 48 px touch area in code; an inline link keeps the height of its line ([`rules.md`](rules.md), "Components").

### Button

Sizes `lg` 52, `md` 44, `sm` 36. Seven tones, drawn in three sets by family, since one set had passed 30 variants (owner, 2026-12-12): `Button` holds the filled tones, `Outline button` the outlined ones and `Text button` the quiet one and the one over a photo. In code they stay one `FoxButton`, whose tones lack `light` until a code slice adds it.

| Tone           | Set              | Look                                  | Used for                                                                                                                                         |
| -------------- | ---------------- | ------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| `primary`      | `Button`         | Orange fill, white label              | The one main action of a screen. Its label is 16 px bold at every size                                                                           |
| `secondary`    | `Button`         | Blue fill (ivory in dark)             | A strong action that is not the main one                                                                                                         |
| `outline`      | `Outline button` | White fill, blue outline              | A neutral action beside a filled one, and the way back in a dialog                                                                               |
| `danger`       | `Outline button` | White fill, red outline and label     | A destructive action as it first appears in a screen                                                                                             |
| `danger-solid` | `Button`         | Red fill, white label                 | Only the final confirmation of a destructive action, in a dialog                                                                                 |
| `text`         | `Text button`    | Label only, in `text/accent`          | A light action done in place: «إعادة إرسال الرمز», «تخطّي». Never the main                                                                       |
| `light`        | `Text button`    | Ivory fill, blue label, in both modes | An action over a photo: «تصفّح» on a banner. Pinned to the light mode so that it reads over any picture, by day and by night (owner, 2026-12-09) |

A destructive action takes two steps: `danger` opens the question, `danger-solid` confirms it. A red fill never stands beside the orange one.

A kind without a fill (`text`, the `ghost` icon button, a link) shows the pressed `bg/track` fill and stays unfilled when disabled (owner, 2026-12-12). The `light` tone is shown on its own photo tiles beside its set, since on the canvas it hardly shows.

### Price button

The main action that carries an amount («إرسال الطلب»): the amount sits in its own light capsule, because white on orange is kept to bold labels of 16 px or larger; the capsule hugs its amount. Height 56, full width. Tones `primary` and `secondary`.

### Icon button

Sizes `md` 40 and `sm` 32. Three tones:

| Tone      | Look                     | Used for                                               |
| --------- | ------------------------ | ------------------------------------------------------ |
| `brand`   | Orange fill, white icon  | The main action of a card: add an item                 |
| `surface` | White fill, thin outline | On the canvas, over a photo and on a coloured surface  |
| `ghost`   | No fill                  | A secondary action inside a card or a field: edit, bin |

### Link

**A link always goes somewhere; an action done in place is a button** (a `Text button`). Two kinds:

| Kind         | Look                                                 | Used for                                   |
| ------------ | ---------------------------------------------------- | ------------------------------------------ |
| `standalone` | Bold label in `text/accent`, with an optional arrow  | «عرض الكل», «تغيير», «نسيت كلمة المرور؟»   |
| `inline`     | The size of the text around it, underlined, `accent` | A link inside a sentence: «شروط الاستخدام» |

The underline sits 4 px below the baseline, 1.5 px thick, with no gaps, so that it clears the dots of the Arabic letters: the text style `body/md-underline` of [`06-tokens.md`](06-tokens.md).

### Countdown button

The last step of a send that can still be stopped: an outlined button, full width and 52 high, that fills with orange from its start over five seconds, its label turning white where it is filled, and sends when full; a press sends at once. The level is set in code: `filling` shows it at a sample level, `full` is the moment it sends. It has no fill of its own, so pressed shows `bg/track` with a `text/primary` label, as every unfilled button. Disabled keeps the `bg/track` fill of the filled buttons (owner, 2026-12-12).

## Chips

Page «Chip»: the three sets with the name of every variant above it; beside each set, a board that shows its other face (`Chip` with its icon, `Option chip` and `Checkbox row` without a price); and the board «Chips · dark» with all of them.

**A chip chooses; it never runs an action** (that is a button). Its shape says its state (owner, 2026-12-07, from eight options): an unselected chip is a pill (`radius/full`), and the selected one takes the buttons' shape, `radius/sm` (12) with the square bottom end corner, on a `bg/selected` fill. So the selection reads by shape and by colour, and the whole system has one signature corner.

| Chip           | Size                    | Used for                                                                                                                        |
| -------------- | ----------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| `Chip`         | `md` 36, `sm` 32        | A filter or a category in a row: «الكل», «مشاوي». An optional icon before the label                                             |
| `Option chip`  | 44, a round mark, price | A choice of one inside an item: a size or a type. The mark fills with orange and a check when selected                          |
| `Checkbox row` | A full-width row, a box | A choice of several inside an item: the add-ons. It has no fill of its own; the box fills with orange and a check when selected |

`Selected` is a property of its own, beside `State` (owner, 2026-12-12): every state is drawn twice, free and selected, so no state is left to code alone.

- **Pressed:** a `bg/track` fill, on which a price takes `text/primary`. A selected chip keeps its fill and tightens its round corners to `radius/xs`, as a button does.
- **Focused:** the buttons' ring, in the shape of the chip under it: a pill around a free chip, the box shape (`radius/md`, square bottom end corner) around a selected one.
- **Disabled:** the buttons' look (`bg/track`, `text/secondary`, no outline). A selected chip keeps its box shape, so the choice still reads; its mark or box turns to a quiet `text/secondary` outline with its check, never orange. The `Checkbox row` has no fill of its own, so it stays unfilled, as every unfilled button (owner, 2026-12-12).

A chip keeps its width in every state, so a row never shifts. An icon inside a chip follows the buttons' rule, and is drawn at `size/16`. A price keeps a no-break space before «ل.س».

## Badges

Page «Badge»: the five sets and the `Ribbon`, each with the name of every variant above it; beside them the boards that show what a variant alone cannot: a count of two digits and «99+», a status badge with the icon of its meaning, a tag without its icon on a card, a strip with its action pressed and focused, a strip whose message runs to two lines, and the ribbon on a photo. The board «Badges · dark» repeats all of them (review of 2026-12-12).

**A badge is read, never pressed.** So the square corner stays the sign of an action or of «you are here» (owner, 2026-12-07, from six options): the current step and the status strip take it, and every other badge is a pill or a circle.

| Badge          | Look                                                                                                                                                                                                                                                                                                | Used for                                                                                                                                                                                                                                               |
| -------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `Count badge`  | 24 or 20 high, as wide as its number and never narrower than high. Tones `brand`, `dark`, `light`; the default is `md`                                                                                                                                                                              | A count on an icon or a tab. `light` only on a selected or a coloured surface                                                                                                                                                                          |
| `Step badge`   | 28 or 40. The current step has the buttons' shape in orange; done and upcoming are circles, an upcoming number in `text/primary`                                                                                                                                                                    | The steps of an order or of a task. A done step shows a check                                                                                                                                                                                          |
| `Status badge` | A pill, 24. `Leading`: a dot, an icon (`Icon`, at 16, 4 from the label) or none. `subtle` or `solid`; danger, warning, success, neutral                                                                                                                                                             | The state of an order, a restaurant or a captain. `solid` exists for danger and neutral only, for the one state that needs action now                                                                                                                  |
| `Tag`          | A pill, `md` 28 or `sm` 24, with an optional icon. `outline` or `filled`. 12 on the icon side, 8 on the other; without the icon the label stays centred                                                                                                                                             | A fact about an item: «توصيل 25 دقيقة». `filled` is an inset on a white card; `outline` goes on any surface. `sm` in a dense row                                                                                                                       |
| `Status strip` | `inline`: full width of the page, the buttons' shape, at least 48 high and taller when the message wraps. `top`: the screen's full width from under the status bar, square. An icon by meaning and an optional link; the link is `pressed`, `focused` or `retrying` (the drop in place of the word) | A message about the whole screen, an order or a section that failed to load (`neutral`, inline). At the top: no connection, new terms, a suspended account. The success tone shows a check; the others the alert icon unless the meaning needs another |
| `Ribbon`       | 24 high, flush in the top start corner of a photo whatever its word, taking the photo's corner                                                                                                                                                                                                      | One word over a dish's photo: «الأكثر طلباً», «جديد»                                                                                                                                                                                                   |

A status always says its state in words: the colour, the dot and the icon only support them. A status badge with an icon takes the status pair of the icons: the glyph in the status colour and the ember in `text/primary`; on the `solid` danger badge it is white, one colour; on the `solid` neutral badge it is the label's colour with the orange ember (2026-12-12).

The action of a status strip is drawn as the inline `Link`, underlined, whatever it does: «التفاصيل» opens a screen, «إعادة المحاولة» retries in place, and both read as something to press (owner, 2026-12-12). It is the strip's own text, styled as the link, so the strip keeps its `Action` property. It takes `text/primary` on every tone, blue in light and ivory in dark: the link's orange in dark read weak on the tinted strips and fell to 4.33 on the neutral one, where ivory gives 11.6 to 15.8 (owner, 2026-12-12). It fills the strip's full height as its touch area, and shows the pressed `bg/track` fill with a `text/primary` label and the focused `border/selected` outline, both drawn on the board. The message wraps rather than shrinks (2026-12-12).

Any badge set on a photo sits flush in the photo's corner, with no gap from either edge, whatever its kind or word (owner, 2026-12-12).

White on orange (2.79) is also accepted for a number of one or two digits, in the `brand` count and the current step (owner, 2026-12-07): the number is short, and the step is known by its shape too. «99+» on the `brand` count is accepted too, as the one count past two digits (owner, 2026-12-12).

## Fields

Page «Field»: the three sets with the name of every variant above it, and the board «Fields · dark».

**A field keeps one shape in every state** (owner, 2026-12-07, from five options): a shape that changes while the user types can read as a fault. So a field always carries the square bottom end corner, like a button, and its state shows in the outline and the fill only:

- **Default and filled:** a `bg/surface` fill and a thin `border/default` outline. A placeholder is `text/secondary`; a typed value is bold `text/primary`.
- **Focused:** a 2 px `border/selected` outline and an orange caret.
- **Error:** a 2 px `border/danger` outline and a message under the field that says what to do, always shown (the property `Error` holds its text). The colour never stands alone.
- **Disabled:** the buttons' look, a `bg/track` fill with no outline.

A field keeps its size in every state: the thicker outline is drawn inside.

| Field          | Look                                                                                                      | Used for                                                                      |
| -------------- | --------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `Search field` | 44 high, `radius/sm`, a search icon and a clear button                                                    | Search only. No label: the placeholder says what is searched                  |
| `Text field`   | A label above a 52 high box, `radius/sm`; one line or several                                             | Any typed text: a name, an address, a note. The label is always shown         |
| `Amount field` | A card in the buttons' shape (`radius/sm`, the square corner), with a caption, a large numeral and a hint | Money typed by hand, one per screen: the cash a captain takes from a customer |

A field differs from the `outline` button by its thin sand outline, its label above and its text at the start; a button has a blue outline and a centred bold label.

**What a field shows** (owner, 2026-12-12, from the review of the page):

- **Placeholder and value are two properties.** An empty state (default, focused, disabled, error) shows the placeholder, `Text` (or `Placeholder` on the amount field); the filled state shows the typed value, `Value` (or `Amount`). So setting a value never changes the placeholder, and the reverse. An error shows the field as the user left it, empty here, with the message that says what to do.
- **The amount field has its own `Error`.** Its message replaces the hint in the error state, as on the text field, and the hint stays the hint.
- **A one-line value never wraps:** a long value in the search field and the one-line text field ends in an ellipsis on one line. A field of several lines starts at 96 high and grows with its text.
- **The clear button is the library's ghost `Icon button`** in its `sm` size, nested in the filled search field with the close icon, so it takes the icon button's pressed and focused states. In code it keeps a touch area as high as the field and 48 wide.
- **The figures in a sample agree:** the filled amount is the amount the hint asks for, and every sample text is one story (an address, a search for a dish).

Figma keeps one value per text property for the whole set, so a sample text cannot differ between the one-line and the multi-line field: both show the same address. The board «Fields · combinations», with its dark copy, shows what the variants alone cannot: the shortcut, the helper in each state, a field while the user types, a disabled field that holds a value, and the clear button pressed and focused.

## Quantity stepper

Page «Stepper»: the set with the name of every variant above it, the board «Stepper · dark», and the board «Stepper · combinations» with its dark copy: the minus and the bin pressed and focused, disabled at one, the minimum and the limit together, and quantities of two and three digits (owner, 2026-12-12).

**The stepper is the add button, opened** (owner, 2026-12-07, from two rounds of options): a frame in the buttons' shape that holds a minus button at the start, the quantity and a plus button at the end, where the add button sits, so the next press lands on the plus without moving (owner, 2026-12-08). The plus has the `brand` icon button's shape and colours, square corner included, drawn in the stepper rather than nested as an instance, because the `Icon button` comes in 32 and 40 and the stepper's inner buttons are 28 and 36 (owner, 2026-12-12); the minus has the same radius on four corners. Sizes `lg` 44 and `sm` 36.

- **At one:** the minus becomes a red bin on a `bg/danger-subtle` fill: one more press removes the item.
- **At one, with nothing to remove** (`min-locked`): where the item cannot be removed, as on the item screen, the minus stays, locked on `bg/track` with `text/secondary` signs.
- **At the limit:** the plus turns to `bg/track` and does nothing.
- **Pressed and focused:** the pressed inner button tightens its corners to `radius/xs`; the plus keeps its orange and the bin its pink, and the minus takes `bg/track`, since its `bg/inset` is too close to the surface to show a press (owner, 2026-12-12). The focus ring sits around the inner button that has the focus. The set's `pressed` and `focused` variants show the plus; the minus and the bin are drawn on the combinations board.
- **Disabled:** the buttons' look: a `bg/track` frame with no outline and `text/secondary` signs; at one it shows the bin, grey.
- **Longer quantities:** the quantity stays on one line and widens from its minimum width, so «100» widens the stepper rather than wrapping.

Used wherever a quantity changes: `lg` on the item screen, `sm` in a cart row and on a card.

## Cards

Page «Card»: the sets `Card`, `Number card` and `Pressable card` with the name of every variant above it, the board «Cards · dark», and the board «Cards · combinations» with its dark copy, which shows the header's options together (title only, with the step, with the link, both, no header), a long title that wraps, the selected card with a long title, and the number card without its unit, without its note and with the figure alone (owner, 2026-12-12); and, for the pressable card, a photo that fills a flush card focused and pressed, a dark card with a heading, and a disabled card with its text in `text/secondary` (owner, 2026-12-12); the clear tone has its own row in the set and on the dark board (owner, 2026-12-14).

**Every card carries the square corner and nothing sits in it**: `radius/sm` on three corners and a square bottom end corner, in every tone. The orange ember that sat in that corner is removed (owner, 2026-12-08).

| Tone       | Look                                                    | Used for                                                              |
| ---------- | ------------------------------------------------------- | --------------------------------------------------------------------- |
| `surface`  | A `bg/surface` fill, a thin outline                     | The default container of a group of content                           |
| `selected` | The same with a 2 px `border/selected` outline, a check | The chosen one of several cards whose choices take several lines      |
| `dark`     | A `bg/selected` fill (ivory in dark)                    | The one card that matters most now: the running order, the amount due |
| `danger`   | A `bg/danger-subtle` fill, a thin `border/danger`       | A card about a fault that needs action: a late order                  |

- **`Card`** holds any content under an optional header: a title at the start, an optional step badge beside it, an optional action at the end, which is a `standalone` link with no arrow (exposed, so its label is set on the card). Sizes `md` and `lg` differ in padding and title size. A long title wraps onto more lines and the step badge stays beside its start; it never runs under the action or the check (owner, 2026-12-12).
- **`Number card`** is the card with fixed content: a caption, one large numeral with its unit, and a note. For one figure read at a glance; never for a list. A long figure shrinks to fit the card rather than wrapping. The set's sample unit is «طلب» in every tone, since Figma keeps one sample per text property for the whole set; the boards show the dark tone with an amount in «ل.س».
- **`Pressable card`** is the card pressed as a whole: a restaurant, a dish, an order (owner, 2026-12-12). It is the bare card surface with the four states and its content in the `Content` slot; it draws nothing inside. `Inset` is `flush` for a photo that runs to the card's edge, which the card clips to its shape, or `md` with the card's padding; `Tone` is `surface`, `dark` or `clear`: `clear` has no ground and no border at rest and takes the `bg/track` ground when pressed, for a row that sits straight on the page such as a cart line (Blocks review, owner, 2026-12-14); on that ground secondary text is too faint, so its content shows it in the primary tone while pressed. Pressed tightens the corners to `radius/xs`, focused adds the `box` focus ring outside the card, and disabled keeps the card as it is: its content shows that it cannot be pressed, with the photo faded and the text in `text/secondary`. A block whose surface is pressed is built on it; a block that is only read is built on `Card`.
- **Selection:** a selected card keeps its fill and takes the outline and the check, never a fill: the filled card is the `dark` tone, and a fill would repaint everything inside. A choice of one or two words is a chip, not a card. A selectable card has no action in its header: the `selected` variants carry no action layer, and their header keeps the room of `space/32` at its end, so that the title never runs under the check (owner, 2026-12-12).

## Progress

Page «Progress»: `Meter`, `Timer bar`, `Stage bar` and `Carousel dots`, each with the name of every variant above it, and the board «Progress · dark». The stage bars sit on their `bg/selected` ground; the white `on-brand` carousel dots are shown again on orange below their set, and the boards «Carousel dots · in use» (light and dark) show them under the banners and on the orange top.

**A bar is a round pill: 8 px thick for the meter and the timer, 6 px for the stage bar** (owner, 2026-12-07: the simplest form). The «you are here» is a mark of its own: the fox's head on the meter, a round dot at the tip of the current stage. The square bottom end corner of the first drawing left with the meter's orange marker (2026-12-09; the text caught up in the progress review, 2026-12-12).

| Bar             | Look                                                                                                                                                                     | Used for                                                            |
| --------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------- |
| `Meter`         | A `bg/selected` fill on a track, from the start; the fox's head riding its head                                                                                          | An amount that nears a goal: the cart's free-delivery meter         |
| `Timer bar`     | The time in digits beside a bar; `late` turns both red and the time counts up with «+»; one time width                                                                   | Time that runs out: a restaurant's or a captain's deadline          |
| `Stage bar`     | Five stages on `bg/selected`: done orange, the current one filling with a marker at its tip, the rest faint                                                              | The stages of an active order on its card, from sent to delivered   |
| `Carousel dots` | A dot per slide, two to six: `size/6` dots, the current one a `size/16` pill; `default` on `bg/track` with a `bg/selected` pill, `on-brand` white rings and a white pill | Which slide of a carousel shows: the banners and the home top block |

- **The fox on the meter** (owner, 2026-12-07, from six options): the fox's head, 32 px, rides the head of the fill: «smile» on the way and «celebrate» at the goal. The heads are instances of `Fox / head / …` from «Fox Drop · Brand». The meter with an orange marker (`Mark=ember`) was removed: the fox is the meter's only mark (owner, 2026-12-09).
- **No fox on the timer or the stage bar.** A late timer is red with its digits; the fox never turns angry or red ([`05-direction.md`](05-direction.md)).
- A bar never stands alone: the meter has its sentence, the timer its digits, the stage bar the order card's stage name.
- The `Step bar` (four steps, done or not) was removed: the `Stage bar` took its place, and no screen named its steps beside it (owner, 2026-12-09).
- **The stage bar's variants follow the order's states:** `Step` 1 to 4 is the current stage for waiting, cooking, on the way or late, and at the door; the fifth stage is the delivered order, which only `Step=done` fills. `Step=5` matched no state and was removed (owner, 2026-12-12). On both boards the stage bars sit on their ground with the same room: 24 above the first name, 40 below the last bar and on each side.
- **The timer's time keeps one width**, wide enough for «+00:00», so the bar does not jump when the timer turns late or gains digits (owner, 2026-12-12). In code its digits are tabular and the time is a left-to-right run, so the «+» stays before the digits ([`backlog.md`](../backlog.md)).
- **Carousel dots** (Blocks review, owner, 2026-12-13): moved from the Blocks page to Progress as a component of its own, `Tone` × `Count` 2 to 6 × `Active`, where `Active` never passes `Count`. The first slide is the rightmost dot, as the screen reads. A carousel holds six slides at most (`rules.md`). On the orange top the dots are white in light and dark alike, the owner's rule of 2026-12-08 (`rules.md`); the lint lists that ring under its accepted contrast.

## Loading

Page «Loading» (owner, 2026-12-13): `Loading indicator` and `Skeleton`, each with the name of every variant above it, and the board «Loading · dark». The `on-brand` loading indicator, white, is shown again on an orange surface beside its set, and the boards «Skeleton · in use» (light and dark) show the home screen while it loads. Progress answers «where am I and how much is left»; this page answers «wait a moment», so the two live apart. `Loading indicator` moved here from «Progress» with every instance still linked (the loading state of `Button` and `Price button` among them).

| Loading             | Look                                                                                                                  | Used for                                                                   |
| ------------------- | --------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| `Loading indicator` | The drop of the logo, faded, filling from the bottom; 16 to 72, `brand` or `on-brand`                                 | A wait with no shape to show: a button's loading state, pull to refresh    |
| `Skeleton`          | A still `bg/track` shape: `block` in the card's box shape, `line` a `radius/full` pill, `circle` a circle (sample 72) | A screen loading its content: one shape for each part, at that part's size |

- **The loading indicator inside a control** takes the colour of the label it replaces (`rules.md`); on its own it is `brand` on a light or dark ground and `on-brand` on an orange surface. Its orange drop on ivory is the accepted brand contrast of [`06-tokens.md`](06-tokens.md).
- **Skeleton** (Blocks review, owner, 2026-12-13): moved from the Blocks page to «Loading» as a component of its own. `block` stands for a card, a banner or the order card and takes their box shape (`radius/sm`, square bottom end corner); `line` stands for a line of text; `circle` for a category sticker, drawn at the sticker's 72. Each instance is resized to the part it stands for. It stays still, with no shimmer and no pulse, and the orange top of the home screen never waits: it shows at once with the logo and the greeting, and skeletons stand only for the parts below it (`rules.md`).

## Basics

Page «Basics»: the four sets with the name of every variant above it and the `Scrim`, the board «Basics · dark», and the board «Basics · in use» with its dark copy: the divider inside a receipt card, the thumbs on a surface (the cart line's 56 and an unavailable dish's faded photo among them), avatars with dotted Arabic letters, «لا» and Latin capitals, and the focus ring around a focused card and a focused chip. The board «Scrim · in use» and its dark copy lay the scrim over the home screen under the sign-in sheet and under the account-status sheet.

**A thing is a box with the square corner; a person is a circle** (owner, 2026-12-07, from four and three options). So a photo of a dish and a captain's picture never look alike, even side by side in one row.

| Basic        | Look                                                                                                | Used for                                                                             |
| ------------ | --------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| `Thumb`      | A square, 48, 56, 96 or 108, in the cards' shape with no ember; the brand placeholder when no photo | The small picture of a thing: a dish in a cart row, a restaurant in a list           |
| `Avatar`     | A circle, 32, 40 or 56, with the first letter of the name; `Ring=active` is 2 px accent             | A person: a captain, a customer, a cashier. The ring marks the one active now        |
| `Divider`    | A 1 px `border/divider` line, `solid` or `dashed`                                                   | `solid` between rows of one group; `dashed` before a total, as on a paper receipt    |
| `Focus ring` | 2 px of `border/selected`, no fill; `box` (`radius/md`, square bottom end corner) or `pill`         | The keyboard focus of anything pressed: placed 4 px outside it, in its focused state |
| `Scrim`      | A full screen of `bg/scrim`: black at 50% in light mode, 70% in dark                                | The dim behind an open sheet or dialog, resized to the screen it covers              |
| `Sheet`      | Canvas ground, round top corners, the handle, content in a slot; `resting` or `dragging`            | Every sheet that rises from the bottom over a `Scrim`; its content is swapped in     |
| `Capsule`    | A `bg/surface` pill that hugs its content in a slot; `default`, `pressed` or `focused`              | A short tappable summary on a busy ground, such as the delivery address on the home  |
| `Dock`       | A `bg/surface` panel, thin `border/default`, round top corners, content in a slot; no states        | What stays pinned to the bottom of a screen above the scroll, such as the cart layer |

A thumb carries no ember: the photo is the content, and a list would repeat the mark on every row. A divider separates rows inside a card; groups are separated by space or by cards, never by a line.

- **The middle thumb is 56** (owner, 2026-12-12): the size of the photo on an approved cart line, so the cart line uses `md` as it is.
- **Inside a card's photo frame the thumb fills the frame** and the frame gives the shape: an item tile or an item row stretches it and squares its corners.
- **The divider's line sits inside its 1 px box**, so it takes no more room than it shows.
- **Sheet** (Blocks review, owner, 2026-12-13): added to «Basics» from the `Bottom sheet` block, whose ground, corners and handle were drawn by hand. It draws only the surface and the handle; what a sheet says is its own content, swapped into `Content`, so the cart can use it too; the far-pin sheet became the `far-pin` kind of `Bottom sheet` (owner, 2026-12-13). `dragging` shows the handle in `border/strong` while the finger holds the sheet. Its boards show each state on a `Scrim`, because the canvas sheet on the canvas board has no edge.
- **Capsule** (Blocks review, owner, 2026-12-13): added to «Basics» from the `Address capsule` block, whose pill was drawn by hand. It draws only the pill, padded `space/8` and `space/12`; what it says is its own content, swapped into `Content`. `pressed` fills it with `bg/track`, as a pressed chip; `focused` puts the pill `Focus ring` 4 px outside it. It is never disabled: a capsule always opens its picker. Under 48 high, it gets a 48 touch area in code, as a chip does.
- **Dock** (Blocks review, owner, 2026-12-14): added to «Basics» from the `Cart layer` block, whose ground was drawn by hand. It draws only the panel: `bg/surface`, a thin `border/default`, `radius/lg` on the top corners and square bottom ones, padded `space/12` on top and `space/16` on the other sides; what it holds is swapped into `Content`. It is pinned, so it never closes, drags or dims the screen: it has no handle, no scrim and no states. A panel that closes is a `Sheet`. The bottom bar can take it too.
- **Scrim** (Blocks review, owner, 2026-12-13): moved from the Blocks page to «Basics» as a component of its own, since it holds no other component and is not a block. It is one layer of `bg/scrim` and nothing else; the token carries the transparency, so no layer or paint opacity is added on top. The screen behind a sheet lays it under the sheet and resizes it to the screen (`rules.md`). A tap on it closes the sheet above it, as a drag down does (owner, 2026-12-13).

## Open

- The thumb in code follows the drawing of 2026-12-12 in a later code slice: `FoxThumb` shows the brand placeholder (light or dark by the theme) where it still shows the bag icon, and its `md` is 56 ([`backlog.md`](../backlog.md)).
- The badges in code follow the drawing of 2026-12-12 in a later code slice, and the registry follows with them: the status badge's `Leading` (dot, icon, none) and its `Icon`, the tag's `sm` size and its sides (12 on the icon side, 8 on the other), the strip's height that grows with its message, its action filling the height, and its icon by meaning, the count badge's `md` default, the strip's action drawn as the underlined link, and the `Ribbon` at 24, which is not coded yet.
- The chips in code follow the drawing of 2026-12-12 in a later code slice: a pressed selected chip tightens its corners, a disabled selected `Option chip` shows a quiet mark (in code it is still orange), the `Option chip` padding is 12 on the mark side and 16 on the other (in code it is reversed), and the `Checkbox row` is not coded yet.
- The fields in code follow the drawing of 2026-12-12 in a later code slice: the clear button as the library's icon button (in code it is its own 32 box), the filled search field's padding of 6 on the clear side, a disabled field's value in `text/secondary` (in code it stays `text/primary`), the one-line ellipsis, and the amount field's own error message apart from its hint.
- The cards in code follow the drawing of 2026-12-12 in a later code slice: the room for the check in a selected card's header, the step badge before the title, the dark tone's slot placeholder, and the ember that `FoxCardFrame` still draws ([`backlog.md`](../backlog.md)).
- No approved screen uses the `selected` card yet: the first flow that chooses between cards confirms it.
- The progress family is not coded yet (`Meter`, `Timer bar`, `Loading indicator`, `Stage bar`): with it come the timer's tabular digits in a left-to-right run, the loading indicator's tone taken from its control's label, and the stage bar's four current stages and `done` ([`backlog.md`](../backlog.md)).
- Left to the flows of phase 7, not decided here: the fox's head changing with the order's stage, an expression for a late order, a small running fox, a meter with two goals, and a «nearly out» state of the timer.
- The thumb and the avatar are drawn without a photo; a photo fills the same shape, and its states (loading, failed) come with the first flow that loads one.
