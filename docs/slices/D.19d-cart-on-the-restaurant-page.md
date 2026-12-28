# D.19d The cart on the restaurant's page

Status: Planned · Tier: T1 · Branch: `feat/restaurant-page-cart`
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

Built: the counter and the heads; what is left; «+» on the rows; the bar; the ember; the logo's way; the spec and the documents. Next: one locked test of the logo waits for the owner's yes to correct it (`opening_test.dart`, «the logo goes from the row into the head»: it counts the page's own `Visibility` too), so that file is not committed yet. The pictures and the critic are done; then the review and `verify`.

## Evidence

## Before deploying

The server of D.18a and D.19a first. New staging APKs of the customer app.

## To check on staging

On a phone: fill a cart by «+» past the minimum and past free delivery; add from a second restaurant; close the restaurant from the panel with a full cart.

## Notes for the next session

- After D.19c. The last of the two pages. When it is merged and the owner has accepted them on a phone, ask about deleting `.claude/state/restaurant/`, with `.claude/state/home/` if it is still there.
- Left out: the cart's screen, the price report and the search's screen, each drawn later.
