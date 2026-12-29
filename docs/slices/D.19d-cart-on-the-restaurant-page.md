# D.19d The cart on the restaurant's page

Status: Done · Tier: T1 · Branch: `feat/restaurant-page-cart`
Spec: CU §9.2, §9.4, §10.1, §10.2, U9, Appendix B; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md#how-the-fox-moves) · Definition of done: CU §19 items 9 (nothing can be added when it should not), 11 (asking before replacing) and 12 (the progress, on this page)

## Goal

A customer fills the cart from the menu with one press, and always sees what is left to the minimum order and to free delivery.

## Plan

The approved drawing is `.claude/state/restaurant/` (owner, 2026-12-28), on the owner's machine only, so this slice is built **locally**. Its states here: `open`, `held`, `below`, `toFree`, `reached`, `other`, `ask`, `shutCart`, `longCart`, and the movements «إضافة فورية», «أول صنف في السلة» and «الوصول إلى التوصيل المجاني».

1. **«+» on a row** (`restaurant/row_counter.dart`, new), in the menu and in its search:
   - no required choice: the item goes in at once, and «+» becomes the counter (`FoxStepper` in its second look: `action` with a bold white number of at least 19), which opens from behind «+» while «+» stays under the finger; «−» is the trash at 1;
   - a required choice, or an item in the cart with choices, a note or several lines: «+» opens its page, and the row says how many are in the cart;
   - nothing can be ordered: «+» is off, with the reason for a screen reader; an unavailable item has none. At 20 «+» is off.
   - Two quick presses are two: the cart changes a line by its key and by one (`cart.dart`), never to a number the screen computed.
2. **What is left** (`restaurant/goal.dart`, new, pure), in integer minor units from the cart's value: to the minimum, then to free delivery, then «توصيلك مجاني». Nothing toward free delivery without a threshold or where the delivery is free already; nothing at all for another restaurant's cart or an amount in another currency. It says what the page knows; the quote still decides in the cart (CU §10.2).
3. **The bar** (`restaurant/cart_dock.dart`): over the cart button one line with the fox's head and a bar that fills: `smile` below the minimum, `happy` toward free delivery, `wink` past 75% of it, `celebrate` when reached.
   - Four more heads join the layers (`asleep`, `celebrate`, `sorry`, `wink`; `smile`, `happy` and `cooking` are there), shown by `FoxHead` (`fox/fox_head.dart`, new), which the order's bar uses too.
   - **No order can be taken:** the state's short message with `cooking` (busy), `asleep` (closed, holiday) or `sorry` (paused, not here), once the message on the page is scrolled away, with or without a cart.
   - **Another restaurant's cart:** «سلة {المطعم}», with no progress.
   - What the bar covers can still be scrolled into sight.
4. **The ember** (`restaurant/ember.dart`, new) goes from what was pressed into the cart's number, which answers once: from «+» and from «أضف» on the item's page. None with reduced motion; a screen reader hears that the item was added.
5. **The logo travels** from the home's card into the page's head and back (`home/opening.dart`), as in the approved home; D.18d left it for this page.
6. **Spec, in the same pull request:** CU §2.7 U40 («+» adds at once or opens the page) and U41 (the line of what is left, with the fox); §9.1, §9.2, §10.1, §10.2, Appendix B; CU-9, CU-11 and CU-12 in the checklist (CU-12 stays a gap for the maximum order, U21); `docs/code`; the brand's README (where the heads are used); the backlog.

Size (workflow §3.1): 60 to 90 minutes, one compaction, measured against D.18e (102 minutes on the computer, after a build in the cloud).

Files:

- The counter and the heads: `packages/core_ui/lib/src/stepper.dart`, `packages/core_ui/test/stepper_test.dart`, `packages/core_ui/widgetbook/lib/lists.dart`, `packages/core_ui/widgetbook/lib/fox.dart`, `scripts/fox-layers.mjs`, `apps/customer/lib/fox.dart`, `apps/customer/lib/src/fox/fox_head.dart` (new), `apps/customer/lib/src/fox/order_fox.dart`, `apps/customer/test/fox_test.dart`.
- `apps/customer/lib/src`: `restaurant/row_counter.dart`, `restaurant/goal.dart`, `restaurant/ember.dart` (three new), `restaurant/cart_dock.dart`, `restaurant/item_row.dart`, `restaurant/menu_search.dart`, `browsing/restaurant_screen.dart`, `item/item_screen.dart`, `cart/cart.dart`, `cart/cart_button.dart`, `home/opening.dart`.
- Strings: `app_ar.arb`.
- `apps/customer/test`: `goal_test.dart`, `row_counter_test.dart`, `cart_dock_test.dart` (three new), `cart_test.dart`, `restaurant_layout_test.dart`, `item_screen_test.dart`, `opening_test.dart`.

Tests written first:

- **What is left:** one unit below, at and over each limit; a threshold under the minimum; no threshold; free already; another restaurant; another currency; each head at its share, 75% itself among them.
- **The counter and the heads:** goldens of the orange look by day and by night; the trash at 1; every head loads.
- **«+»:** every case of point 1; quick presses are all counted, by «+» and by «−»; the last one off empties the cart and the bar leaves; the row, the search and the bar agree; a change made in the cart shows on coming back.
- **CU-9:** in every blocked state nothing is added from the row, the search or the item's page.
- **CU-11:** «+» with another restaurant's cart asks; cancel keeps it; a new cart holds the new item only.
- **The bar:** the blocked line never together with the message it repeats, never missing when that is away; a new face only when what is left changes its kind.
- **The movements:** at 0, 35, 70 and 100%; the page left while the ember flies; the logo back midway; still with reduced motion.
- **Layout:** the nine states at 390×844 and 360×640, at 100% and at 130% with Android's own table, with four-digit amounts.

Checkpoints: the counter and the heads; what is left; «+» and the counter; the bar; the ember; the logo; spec and evidence.

## Stopped at

Done: everything of the plan is built, reviewed and measured.

## Evidence

- **Tests:** the plan's list, seen to fail first and then locked. One locked test was corrected with the owner's yes (2026-12-29): «the logo goes from the row into the head» counted the page's own `Visibility`; it takes the logo's now, and holds too that the row's logo and its copy are hidden, as the owner asked. That part was seen to fail with each hiding taken away. New beside them: `cart_dock_other_test.dart`, `cart_store_test.dart`.
- **Pictures** (`node scripts/local-run.mjs screens restaurant`): the nine states and what the critic asked for, by day, by night and at 360×640 with 130% text, and the movements. What they showed, fixed: the question of a new cart could not be read when night came while it was open.
- **`critic`**, one round, six findings. Two fixed: over another restaurant's cart the reason names its restaurant («{restaurant}: {reason}», a wording that is not in the drawing), and the other cart's long name takes two lines. One left as it is; three are in the backlog.
- **`reviewer`** (medium), two rounds, nothing blocking. Fixed: a quick «+» after the trash was lost, since the cart was emptied on the phone before it was on the screen (`cart.dart` shows each change at once and stores them in their order); two failed saves left one on the screen; a wrong citation; and checkout could say for a moment that the cart is empty while the order was being sent (this last one without a test of its own).
- **On the owner's phone** (Galaxy A56, profile build, three rounds; `measure.mjs restaurant`, `menu`, `note`, `counter`, `item`), with D.19b's and D.19c's movements:

  | Step                   | Frames | Build p99 / max (ms) | Raster p99 / max (ms) | Late  | Result                  |
  | ---------------------- | ------ | -------------------- | --------------------- | ----- | ----------------------- |
  | `restaurant/open`      | 275    | 15.3 / 20.4          | 13.8 / 16.9           | 31.3% | **hitches**             |
  | `restaurant/scroll`    | 978    | 3.7 / 12.1           | 7.7 / 28.1            | 0.4%  | one slow frame          |
  | `restaurant/fling`     | 1108   | 3.7 / 5.1            | 7.0 / 26.0            | 0.3%  | one slow frame          |
  | `restaurant/choose`    | 267    | 4.2 / 4.7            | 6.6 / 7.7             | 0.0%  | smooth                  |
  | `restaurant/find`      | 160    | 13.9 / 16.7          | 14.5 / 14.8           | 8.1%  | **hitches**             |
  | `restaurant/keys-away` | 109    | 5.7 / 6.5            | 12.1 / 16.0           | 3.7%  | **hitches**             |
  | `restaurant/found`     | 185    | 7.6 / 10.0           | 10.8 / 13.1           | 3.8%  | **hitches**             |
  | `restaurant/close`     | 192    | 21.4 / 22.7          | 20.0 / 20.3           | 16.1% | **hitches**             |
  | `menu/open`            | 337    | 22.5 / 23.8          | 13.2 / 14.6           | 25.2% | **hitches**             |
  | `menu/scroll`          | 992    | 3.6 / 6.1            | 7.7 / 28.1            | 0.6%  | one slow frame          |
  | `menu/fling`           | 1106   | 3.6 / 7.3            | 7.3 / 27.1            | 0.5%  | one slow frame          |
  | `menu/choose`          | 267    | 4.1 / 4.3            | 7.0 / 8.6             | 0.4%  | smooth                  |
  | `menu/close`           | 197    | 23.3 / 23.7          | 19.2 / 20.8           | 16.8% | **hitches**             |
  | `note/write`           | 152    | 4.9 / 5.0            | 9.8 / 10.7            | 2.0%  | smooth                  |
  | `note/letters`         | 24     | 3.2 / 3.2            | 10.9 / 10.9           | 20.8% | too few frames to judge |
  | `note/keys-away`       | 63     | 5.1 / 5.1            | 11.3 / 11.3           | 3.2%  | **hitches**             |
  | `note/close`           | 234    | 23.3 / 28.1          | 10.0 / 14.3           | 6.4%  | **hitches**             |
  | `counter/first`        | 357    | 3.0 / 8.1            | 5.3 / 7.9             | 0.0%  | smooth                  |
  | `counter/more`         | 358    | 3.6 / 5.8            | 5.3 / 6.0             | 0.0%  | smooth                  |
  | `counter/less`         | 188    | 6.2 / 6.8            | 5.3 / 6.1             | 0.0%  | smooth                  |
  | `counter/last-off`     | 216    | 4.3 / 4.7            | 5.4 / 7.8             | 0.0%  | smooth                  |
  | `counter/close`        | 195    | 23.2 / 25.2          | 20.3 / 20.5           | 19.0% | **hitches**             |
  | `item/open`            | 243    | 18.5 / 19.7          | 8.6 / 9.4             | 3.7%  | **hitches**             |
  | `item/miss`            | 345    | 3.0 / 10.2           | 4.6 / 5.6             | 0.9%  | smooth                  |
  | `item/size`            | 235    | 10.9 / 13.7          | 4.8 / 8.0             | 1.3%  | smooth                  |
  | `item/scroll`          | 1080   | 2.2 / 7.4            | 7.5 / 22.9            | 0.6%  | one slow frame          |
  | `item/fling`           | 747    | 1.8 / 3.2            | 7.8 / 19.1            | 0.8%  | one slow frame          |
  | `item/close`           | 237    | 16.6 / 20.9          | 8.3 / 8.9             | 2.1%  | one slow frame          |
  | `item/add`             | 392    | 9.5 / 28.6           | 7.1 / 11.6            | 1.8%  | one slow frame          |

  What this slice adds on the page («+», the counter, the ember, the bar) is smooth: no frame was late. The pages that open from a card and go back into it are over the target, as before the restaurant's page was built (`docs/performance/customer-app.md`, problem 1): closing is better than then (16 to 19% late, it was 43%), opening is worse (25 to 31%, it was 15%), with a build of 20 to 25 ms as the page comes or goes. How much of the opening is the logo's and how much is D.19c's page was not separated. `item/open` (3.7%), the longest builds of `item/close` and `item/add`, `note/close`, and the search's keyboard are a little over too. All of it is one item in the backlog.

- **The check:** `node scripts/verify.mjs --changed`: "the checks of the change passed", the known `core_auth` session renewal test among them. A run before it stopped at the format step, as in D.19b: Windows could not list a path of the profile build under `apps/customer/build/`, longer than 260; that cache of Gradle was deleted.
- **What it took:** from 01:10 to 03:35 on 2026-12-29, about 2 h 25 min with the waits for the owner's two answers, against the plan's 60 to 90 minutes, and three compactions where it expected one. The plan's code was finished about 01:40; from there to the pull request about 1 h 55 min (D.19b 1 h 55 min, D.19c 1 h 20 min): the pictures and the two reviews with their fixes, then the phone, whose profile build failed twice for a missing flag (now in `measure.mjs`) and cost about 17 minutes.

## Before deploying

The server of D.18a and D.19a first. New staging APKs of the customer app.

## To check on staging

On a phone: fill a cart by «+» past the minimum and past free delivery; add from a second restaurant; close the restaurant from the panel with a full cart.

## Notes for the next session

- After D.19c. The last of the two pages. When it is merged and the owner has accepted them on a phone, ask about deleting `.claude/state/restaurant/`, with `.claude/state/home/` if it is still there.
- Left out: the cart's screen, the price report and the search's screen, each drawn later.
