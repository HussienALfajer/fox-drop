# D.18e The running order, the cart and «اطلب مرة أخرى» on the home

Status: Planned · Tier: T1 · Branch: `feat/home-orders`
Spec: CU §6.1, §8.1, §8.4, §10.1, §11.1, §11.2, §12.3, §4.3, Appendix B; U18; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md#how-the-fox-moves) «The one exception, the running order» · Definition of done: CU §19 items 16 (on the home), 25 (reorder) and 27 (an active order is never hidden)

## Goal

A customer with an order sees it first on the home, alive: what is happening, when it arrives and what to pay. Their cart is one press away, and a past order returns to the cart from the home.

## Plan

The approved drawing is `.claude/state/home/` (owner, 2026-12-27), on the owner's machine only and ignored by Git, so this slice is built **locally**. Look at the live page, `out/index.html`; the pictures `out/full-day.png`, `day-*.png` and `night-*.png` show an older order card and bottom bar. Final: the card «المشهد» (`o-scene`). Ignore `alt/` and `out/alt*`. The states of this slice: `cart`, `order`, `both`, `many`, `catOrder`, and «اطلب مرة أخرى» in `user`.

1. **The orders stay live** (`orders/order_live.dart`): the home follows each active order by the feed the order's screen uses (its channel, and polling while the socket is down), and lets go when the home is covered or in the background. The list of active orders is read again on coming back to the home or the app, and after an order is placed. An order that ends leaves the home, and the order's own screen tells how.
2. **The card** (`home/order_card.dart`, new): the fox doing what the stage is (D.18b); before acceptance the range of §8.4, after it «يصل حوالي {الساعة}»; the five steps of §11.1; the title of §11.2, from `titleOf`, so the home and the order's screen never say different things; «المبلغ نقداً», which is the amount due now after an outcome that changed it (§11.6) and is absent when nothing is to be paid; «تتبع الطلب». Several orders stand side by side, the newest first.
   - An arrival at the door or a changed time shows on the card without the page moving under the finger.
3. **The thin bar** (`home/dock.dart`, new): once the card is scrolled away, and on «البحث», the order shrinks to a bar with the fox's head above the tabs; with several, their number, which opens their list. It is never shown together with the card.
4. **The cart button**, in the same place: the number of items and their value, narrow beside the order's bar. The numbers roll without moving what is around them.
5. **«اطلب مرة أخرى»** (`home/again_rail.dart`, new): up to 10 past orders from the first page of the history of D.18a (the last 20 past orders; older ones are not looked for), with `orderAgain` true and a restaurant that is on this home, one for each restaurant, the newest. Twenty orders from one restaurant make one card. Each has its first items, its total and when.
   - «أعد الطلب» reads the order and rebuilds the cart by the existing rules (`order_again.dart`: today's prices, the notes, never the code), then the button calmly says «في السلة». It does **not** open the cart, unlike the order's screen.
   - Another restaurant's cart is asked about before it is replaced. Skipped items are named under the card. A failure says so there, and nothing in the cart has changed. «في السلة» never shows before it is true.
   - Shown to a signed-in customer only, under an order's card, before the categories.
6. **With an order running** the banners move under the first section (owner, 2026-12-27).
7. **The update and maintenance screen** keeps its way to the order (CU §4.2, §4.7): `ActiveOrdersBar` moves to it, unchanged.
8. **Spec, in the same pull request:** CU §2 a decision for each change; §6.1 (the card, then the bar; the cart beside it), §8.1 («اطلب مرة أخرى», the banners' place), §12.3 (from the home), Appendix B; CU-16, CU-25 and CU-27 in the checklist; `docs/code`.

Files (hand-written, 21; generated files and documents apart):

- `apps/customer/lib/src` (13): `home_screen.dart`, `home/order_card.dart`, `home/dock.dart`, `home/again_rail.dart`, `home/rolling_digits.dart` (four new), `home/shell.dart`, `browsing/home_sections.dart`, `orders/order_live.dart`, `orders/order_again.dart`, `orders/order_again_section.dart`, `orders/my_orders.dart`, `orders/active_orders_bar.dart` (new, moved), `blocked_screen.dart`.
- Strings (1): `app_ar.arb`.
- `apps/customer/test` (7): `order_card_test.dart`, `dock_test.dart`, `again_rail_test.dart` (three new), `home_layout_test.dart`, `orders_test.dart`, `cart_test.dart`, `platform_test.dart`.

Tests written first:

- **CU-16 on the home:** each status from `placed` to `arrived` has its title, step and fox; a live event and a poll both move it; the time changed by operations; an outcome that changed the amount; a re-delivery shows no amount; the end takes the card away; two orders, one of which ends.
- **It lets go:** no channel and no polling while the home is covered or in the background; both return with it.
- **Bar and card:** never together, never neither; on «البحث»; with a cart, without one, with several orders; the update screen keeps the order.
- **Cart button:** numbers and value follow every change, a cart that expired is gone, long amounts fit at 360 wide.
- **CU-25:** today's prices; the skipped items named; a refused replacement changes nothing; a restaurant that is gone; no connection; a second press while waiting sends nothing; a guest has no rail; an order whose restaurant is not on this home is absent; twenty orders from one restaurant make one card.
- **Layout:** no overflow at 360×640 and at 130% text; reduced motion is still; what is around a changing number keeps its place.

Checkpoints: the live orders; the card; the bar and the cart; «اطلب مرة أخرى»; spec and evidence.

## Stopped at

Not started.

## Evidence

## Before deploying

The server of D.18a first. New staging APKs of the customer app.

## To check on staging

On a phone, with the restaurant and captain apps or the panel moving the order: place one and watch the card through every stage from the home; scroll until the bar replaces it; order again from the home with another restaurant's cart full.

## Notes for the next session

- After D.18d, the last of the home. When it is merged and the owner has accepted the home on a phone, ask about deleting `.claude/state/home/`.
- The captain and restaurant apps have no sign-in screen yet, so on staging the panel moves the order.
- The backlog's account channel would replace following each order apart; it is not needed for one or two orders.
