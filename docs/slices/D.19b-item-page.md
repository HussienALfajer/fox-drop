# D.19b The item's page

Status: Done · Tier: T1 (effort high for the choice and its price) · Branch: `feat/item-page`
Spec: CU §9.2, §9.3, §9.4, §10.1, Q25, Appendix B; [design method](../process/design-method.md) §4, §5 · Definition of done: CU §19 items 10 and 13 (the item's note)

## Goal

A customer opens an item as a full page, chooses, sees the exact price on the button, and adds it or saves a change to a line of the cart.

## Plan

The approved drawing is `.claude/state/restaurant/` (owner, 2026-12-28), on the owner's machine only, so this slice is built **locally**. Its states here: `item`, `must`, `done`, `miss`, `kinds`, `full`, `bare`, `longItem`, `longOpts`, `typing`, `phone`, `most`, `offItem`, `shutItem`, `edit`, `ask`. The page opens from today's menu rows until D.19c replaces them.

**The parts,** in `core_ui`, each with its page in the workshop and its goldens, by day and by night:

- **`FoxOption`** (`option.dart`, new): one choice of a group, as a whole row that is pressed: a circle for one of a few, a square with the `sm` corner for several; the name over as many lines as it needs; a price at the end; faded with its reason when it cannot be picked. Chosen, the mark is `action` with white in it, and it settles in with the drawing's springs. It takes plain texts, never an API model.
- **`FoxStepper`** (`stepper.dart`, new): «−», the number, «+», on `sunken`. Each side is a 48 target and has its words for a screen reader. The menu's orange look comes with D.19d.
- **A field of several lines** in `text_field.dart`: the shape, edge, label, note and refusal of `FoxTextField`, with the corner of the drawing in place of the pill, and the count when little is left.
- **The tick box** (`FoxTick`) turns orange too, so the app has one tick box: today only the terms on «أكمل بياناتك» use it. `FoxChoice`, a whole filled tile, stays blue.

**The page:**

1. **The choice and its price** (`cart/item_choice.dart`), before any screen. Integer minor units, never a float.
   - A required choice of one changes and is never left empty; an optional one can be taken off. A press over the maximum changes nothing and is answered.
   - Until the required choices are complete the price is «من» with the least it can still be: what is chosen and the cheapest available ones for the rest. With nothing chosen that is the menu's `fromPrice`, so the two never differ again.
   - In a required choice of one, each option shows its price **over the cheapest available one**, because «من» holds the cheapest already. In any other group, its own delta.
   - An option in another currency than the item: no «من» and no sum, as the server does.
   - **A phone number in a note** is refused by the rule of D.19a (`hasPhoneNumber`, both notes): separators between the digits do not hide it. Ordering again (`rebuildLines`) leaves out a past note that the rule now refuses and keeps the line.
   - The most that can be added is 20 less what an equal line of the cart holds (the line being edited not counted).
2. **The page** (`item/item_screen.dart`, new), a route under the restaurant's, `items/:itemId`, that reads the restaurant's page already read. The top bar turns solid before the words reach it and says the name only once it is behind it. Without a photo the name starts at the top.
   - **The groups** (`item/option_group.dart`, new): the rule, how many are chosen, «إجباري» that becomes «تم», the maximum's message in place.
   - **The note** (`item/item_note.dart`, new): refused with a phone number, the letters left from the last 30.
   - **The footer** (`item/item_footer.dart`, new) over the keyboard: the counter and «أضف — {المبلغ}», or «حفظ — {المبلغ}» for a cart's line; over them why it cannot be ordered (the item's reason first, then the restaurant's state or «لا يوصل إلى هذا العنوان») or why no more can be added.
   - **A missing required choice:** the page scrolls to the first, marks every one, and they shake once at every press; no shake with reduced motion. A refused note scrolls to it.
3. **The photo travels** from what was pressed to the top and back (`item/item_route.dart`, new), the words a little after it. Back when the page is scrolled, when the photo is out of sight or gone, and with reduced motion: a fade. The phone's back in the middle turns it round.
4. **A new read while the page is open:** a chosen option that is no longer available is released and its group asks again; a new price shows on the button; an item no longer in the menu stays with its last content and «غير متوفر حالياً».
5. **Another restaurant's cart** is asked about before anything is lost: the question of D.18e moves out of `again_rail.dart` to `cart/new_cart_question.dart` (new) and serves both.
6. **From the cart,** «تعديل» opens the page on its line, found by `CartLine.key`, never by its index: `replace` takes the key. A line whose option is gone opens with that group to choose again. `ItemSheet` is deleted.
7. **Spec, in the same pull request:** CU §2.7 (new, «Owner decisions on the restaurant and item pages (2026-12-28)») U35 (the item is a page) and U36 (the price over the cheapest); §9.4, §6 and §10.1 («item sheet» becomes the page, the maximum's messages, «حفظ»), Appendix B; CU-10 in the checklist and in §19; `design-method.md` §5 (the orange exception for the counter, the radio and the tick box: white on it is 2.79:1); `docs/code` of `core_ui` and the customer app.

**Where the drawing gives way:** the question of a new cart has the close button and the words of the one approved on the home (D.18e).

Size (workflow §3.1): 90 to 130 minutes, one or two compactions, measured against D.17 (one screen with its components: 166 minutes, three). Over 130 minutes, the rule is looked at again with the owner before D.19c is built.

Files:

- `packages/core_ui`: `lib/src/option.dart`, `lib/src/stepper.dart` (two new), `lib/src/text_field.dart`, `lib/src/tick.dart`, `lib/core_ui.dart`; `test/option_test.dart`, `test/stepper_test.dart` (two new), `test/text_field_test.dart`, `test/tick_test.dart`; `widgetbook/lib/lists.dart`, `widgetbook/lib/fields.dart`, `widgetbook/lib/main.dart`.
- `apps/customer/lib/src`: `item/item_screen.dart`, `item/option_group.dart`, `item/item_note.dart`, `item/item_footer.dart`, `item/item_route.dart`, `cart/new_cart_question.dart` (six new), `cart/item_choice.dart`, `cart/cart.dart`, `cart/cart_screen.dart`, `cart/item_sheet.dart` (deleted), `home/again_rail.dart`, `orders/order_again.dart`, `browsing/restaurant_screen.dart`, `router.dart`.
- Strings and checks: `app_ar.arb`; `scripts/raw-values.mjs` (`item/` and `new_cart_question.dart` join the designed).
- `apps/customer/test`: `item_choice_test.dart`, `item_screen_test.dart`, `item_route_test.dart`, `item_layout_test.dart` (four new), `cart_test.dart`, `orders_test.dart`, `browsing_test.dart`, `fixtures.dart`.

Tests written first:

- **The parts:** a golden for each state of the option (empty, chosen, unavailable; circle and square; a long name with a long price) at 100% and 130%; the whole row is the target; a screen reader meets a radio button or a tick box with its price and its reason; an unavailable one takes no press. The stepper: each end disabled, two quick presses are two, 48 targets, the number read once. The field: several lines, refused, focused, the count. The new tick.
- **The note's rule:** the list of notes, refused and accepted, of D.19a's test; ordering again leaves out a refused note and keeps the line.
- **The choice:** each rule of point 1; a group of two to four with the cheapest unavailable; the price on the button equals the line's price times its quantity, for every order of the choices.
- **CU-10:** the scroll to the first missing group with several groups between; all are marked; nothing is added; a choice clears its mark; the second press shakes again.
- **The page:** the maximum's message and its end; 15 in the cart leave 5; the phone number; an unavailable item and each blocked state open for reading with the button off and the reason; «حفظ» joins an equal line, and changes the right line when another was removed meanwhile.
- **A new read:** the three cases of point 4.
- **Another cart:** cancel changes nothing; a new cart holds the new item only.
- **The way in and back:** turned round midway; two quick presses open one page; the row scrolled away; reduced motion.
- **Layout:** each state at 390×844 and 360×640, at 100% and at 130% with Android's own table: nothing overflows, every target is 48, the button is over the keyboard.

Checkpoints: the parts; the choice; the page and its groups; the note and the footer; the photo; the cart's edit; spec and evidence.

## Stopped at

Done. Left for later, in `docs/backlog.md`: the way in and out measured on a phone, and two rare cases of the review.

## Evidence

- **Tests:** `item_choice_test.dart`, `item_screen_test.dart`, `item_route_test.dart` and `item_layout_test.dart` hold the plan's list, seen to fail first and then locked; `item_arrival_test.dart` holds what the emulator showed, `item_saving_test.dart` and `text_area_length_test.dart` (`core_ui`) what the review found. The rest of the customer app's tests pass with them.
- **On an Android 16 emulator** (profile build, the brand's fonts, answers of the drawing's content): every state of the plan by day, the main ones by night and at 360×640 with 130% text, and the movements recorded. What it showed, all fixed:
  - the menu vanished in the first frame of the way in and came back in the last one of the way out, in place of fading;
  - the photo was missing for one frame at the start of the way back;
  - an unavailable item's photo was fainter than in the drawing, and travelled in colour;
  - the reason of a refused note stood behind the footer over the keyboard;
  - the page went 16 too little to a missing choice, and the foot of the price was cut under the bar;
  - the reason of a refused note stayed half hidden when typed fast, and the ground behind the phone's bar had no width (after the critic's round).
- **`critic`**, one round, four findings, all fixed: the button took two lines where the drawing drops its dash; the count of the letters left and the field's own edge stood behind the footer; the phone's icons were hard to read over a photo by day. An amount of four digits with «من» still takes two lines at 360×640 with 130% text: it does not fit.
- **`reviewer`** (medium), two rounds, nothing blocking: three should-fix and four minor findings, all fixed with tests (how many was lost when the note equalled another line for a moment; the price under the name did not follow the choice; a letter typed in a full note removed its end, and a mark its letter; a failed save would add twice; the way back or another page during the save).
- **Not seen on a device:** the loading and the failed read, an item that left the menu, and an edited line whose option is off; tests hold them. TalkBack and an iPhone were not tried.
- **On the owner's phone** (Galaxy A56, profile build, two rounds; `measure.mjs item note`):

  | Step             | Frames | Build p99 / max (ms) | Raster p99 / max (ms) | Late  | Result                  |
  | ---------------- | ------ | -------------------- | --------------------- | ----- | ----------------------- |
  | `item/open`      | 164    | 13.9 / 14.3          | 6.6 / 7.5             | 1.2%  | smooth                  |
  | `item/miss`      | 230    | 2.4 / 9.9            | 4.7 / 9.5             | 0.9%  | smooth                  |
  | `item/size`      | 156    | 5.8 / 11.6           | 5.6 / 6.0             | 0.6%  | smooth                  |
  | `item/scroll`    | 698    | 1.9 / 2.5            | 7.7 / 23.3            | 0.7%  | one slow frame          |
  | `item/fling`     | 494    | 1.7 / 2.3            | 8.0 / 20.0            | 0.8%  | one slow frame          |
  | `item/close`     | 163    | 8.5 / 10.7           | 6.5 / 6.5             | 1.2%  | smooth                  |
  | `item/add`       | 135    | 8.9 / 10.9           | 6.7 / 9.1             | 2.2%  | smooth                  |
  | `note/write`     | 105    | 4.0 / 5.5            | 9.6 / 11.1            | 1.9%  | smooth                  |
  | `note/letters`   | 16     | 4.4 / 4.4            | 14.8 / 14.8           | 25.0% | too few frames to judge |
  | `note/keys-away` | 42     | 4.2 / 4.2            | 8.3 / 8.3             | 0.0%  | smooth                  |
  | `note/close`     | 157    | 9.7 / 13.0           | 11.0 / 11.4           | 6.4%  | over the target         |

  This was before the fixes above; the way in and out now also draws the menu that fades under it. The phone was in use, then off the cable, when the last build was ready.

- **On the emulator, the last build** (the owner's choice in place of the phone, 2026-12-28; three rounds, 60 Hz, with the accepted restaurant's page beside it):

  | Step             | Frames | Build p99 / max (ms) | Raster p99 / max (ms) | Late  |
  | ---------------- | ------ | -------------------- | --------------------- | ----- |
  | `item/open`      | 126    | 13.8 / 16.4          | 19.0 / 19.5           | 63.5% |
  | `item/miss`      | 177    | 2.6 / 2.7            | 8.2 / 11.0            | 0.6%  |
  | `item/size`      | 119    | 2.9 / 3.1            | 8.0 / 10.7            | 0.8%  |
  | `item/scroll`    | 549    | 2.4 / 4.5            | 18.7 / 21.8           | 55.6% |
  | `item/fling`     | 375    | 2.1 / 2.4            | 17.9 / 18.1           | 7.2%  |
  | `item/close`     | 129    | 6.6 / 8.2            | 19.4 / 20.2           | 62.8% |
  | `item/add`       | 99     | 3.9 / 3.9            | 7.6 / 7.6             | 0.0%  |
  | `note/write`     | 85     | 9.6 / 9.6            | 46.9 / 46.9           | 28.2% |
  | `note/letters`   | 20     | 7.7 / 7.7            | 7.1 / 7.1             | 0.0%  |
  | `note/keys-away` | 58     | 2.5 / 2.5            | 5.2 / 5.2             | 0.0%  |
  | `note/close`     | 132    | 5.0 / 5.0            | 16.7 / 16.8           | 6.8%  |
  | `restaurant/*`   | 1414   | 11.2 / 11.5          | 56.2 / 56.2           | 9–98% |

  The build times hold: no frame over 16.7 ms. The raster times are the emulator's own drawing and decide nothing: one round before these gave `item/open` 2.4% late with 11.5 ms at most, and the restaurant's page, unchanged here, gives up to 98%. So the raster of the last build on a phone is not known.

- **The check:** `node scripts/verify.mjs --changed`: "the checks of the change passed" (the customer app's 956 tests among them). A first run stopped at the format step: Windows could not list a path of the profile build under `apps/customer/build/`, longer than 260; the code itself was formatted. The build's folders were set aside for the second run.
- **What it took:** about 2 h 25 min from 18:48 to 21:13, waits for four profile builds included, and three compactions. Over the 130 minutes of the size rule: look at the rule with the owner before D.19c is built.

## Before deploying

New staging APKs of the customer app, with D.19d.

## To check on staging

On a phone: an item with a required size, «أضف» before choosing; the price beside the menu's «من»; a note with a phone number; a change from the cart.

## Notes for the next session

- Can run beside D.19a: no code file in common. If D.19a is merged first, take its list of notes from its test; else write the same list from its plan.
- The ember that flies into the cart when an item is added is D.19d's, with the bar it lands in.
- Left out: an item of the search opens its restaurant's page, as today.
