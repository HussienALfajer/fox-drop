# D.18e The running order, the cart and «اطلب مرة أخرى» on the home

Status: Built and seen on a phone, waits for the owner's word · Tier: T1 · Branch: `feat/home-orders`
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

Built, on `main` (2026-12-28), reviewed, and seen on the owner's phone against the local server. Left: the owner's word on the two lists under «Notes for the next session», then the roadmap, `gh pr ready` and auto-merge.

## Evidence

- Every test of the customer app passes (789). New: `order_card_test.dart`, `dock_test.dart` and `again_rail_test.dart` hold the plan's list; `home_full_layout_test.dart` has eight more states with long names and amounts at 390×844 and 360×640, at 100% and 130%: nothing overflows, every target is 48. They were written after their code, not before as the plan asks; four of the review's fixes were taken out again to see their tests fail.
- `node scripts/verify.mjs --changed` in the cloud: hooks and scripts, design values, Prettier, Dart analysis, format and every Flutter test of the eight packages passed. Its web steps need Chromium, which that machine does not have: CI runs them.
- `reviewer` (medium, two rounds): one blocking finding (an order placed after the app began under another screen, as a notification opens it, was missing from the home), one to fix and four minor; the second round found one more to fix, with reduced motion. All fixed, each with a test.
- `critic` (two rounds) on 23 states drawn by the app's widgets, by day and by night at 390×844 and at 360×640 with 130% text, beside the approved drawing: six findings, all fixed. The pictures used another typeface.
- **On `main` (2026-12-28):** `node scripts/verify.mjs --changed` passes on the final tree; the server and web steps are skipped there, as nothing they read changed.
- **On an Android 16 emulator** (debug, the brand's fonts), before the last fixes: every state by day and by night, the cards also at 360×640 with 130% text, and the movements, an order that ends during a fling among them.
- **On the owner's phone** (Galaxy A56, Android 17, 384 wide, dark, debug, through a proxy that answers the states): all five stages, the free re-delivery, several orders and their list, the bar alone and beside the cart, long names, the replace question and a skipped item; and the movements: an order that comes, a stage that changes, the card giving way to the bar and back, the order and the cart opening and the phone's back midway, the rolling digits.
- What the two devices showed, fixed with tests seen to fail first: a press beside the bar opened the hidden restaurant under it; what left the home left a hole; beside the cart at 384 wide the bar lost the head, the restaurant and the time for want of two points.
- `reviewer` (medium, two more rounds): two orders were centred on a wide screen, and the time stood on the wrong side of a Latin name; both fixed with tests. `critic` (two more rounds): five findings, all fixed.
- **Not seen:** the bars at 360×640 with 130% text on a device (widget tests cover the size); the order's bar on a live socket; a screen reader; how smooth a release build is; the update and maintenance screens with an order; an order that ends, on the last build.

## Before deploying

The server of D.18a first. New staging APKs of the customer app.

## To check on staging

On a phone, with the restaurant and captain apps or the panel moving the order: place one and watch the card through every stage from the home; scroll until the bar replaces it; order again from the home with another restaurant's cart full.

## Left

1. **The owner's word** on what was not drawn and where the drawing gives way (below). Then the roadmap, `gh pr ready` and auto-merge.
2. **The server of D.18a on staging.** It is not there (checked 2026-12-28: `/v1/customer/categories` answers without `drawing`): `deploy-staging` is skipped on `main` since 2026-11-19, a fix the owner has postponed. The past orders of the home come from that server, so no staging app is built from here before it.
3. **New staging APKs** of the customer app after that, and «To check on staging».

## Notes for the next session

- **Where the approved drawing gives way to the spec; show these to the owner:**

  | In the drawing                                                  | Built                                                                                             |
  | --------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
  | The steps fill 1, 2, 3, 4, 5 from «بانتظار التأكيد» to the door | CU §11.1: 1, 2, 2, 3 and 4 of 5; the fifth is the delivery itself, when the order leaves the home |
  | «وقت الوصول» / «بعد التأكيد» before acceptance                  | «يصل خلال» with the range of CU §8.4, as this slice's plan says                                   |
  | Several orders: the bar grows into a panel                      | The app's sheet with the same rows                                                                |
  | A failure of «أعد الطلب» floats over the bar for 4 seconds      | It stands under the past orders, as this slice's plan says, and the page moves it over the cart   |
  | Several orders beside the cart: «طلباتك الجارية» alone          | «طلباتك الجارية: 2»: CU §6.1 wants their number                                                   |

- **Not drawn, decided here; show them to the owner:**
  - at the door with nothing to pay: «لن تدفع شيئاً»; a free re-delivery says so in the restaurant's line
  - a cart from the same restaurant is asked about too, with «هل تفرغها وتضع طلبك السابق مكانها؟»
  - while the home asks for a place, and in a chosen category once the card is scrolled away, the order is the bar
  - the banners go back up when the last order ends; without a restaurant section they do not move
  - the past orders stand under the banners that open the page
  - days are the city's: «اليوم», «أمس», «منذ 5 أيام», then the date after 30
  - with large text the amount stands under its words
  - beside the cart, with little room, the bar drops the time, then the head, then the restaurant; the state is never cut
- **More files than the plan:** `home/steady.dart` (what comes and goes without moving the page), `fox/in_sight.dart` (from the fox's file), `parts.dart`, `cart.dart`, `refresh.dart`, `router.dart` and `restaurant_card.dart`; in `core_ui` the button that is low inside a card, and a sheet now covers the tabs' bar; `FakeServer` answers one method of a path.

- The last of the home. When it is merged and the owner has accepted the home on a phone, ask about deleting `.claude/state/home/`.
- The captain and restaurant apps have no sign-in screen yet, so on staging the panel moves the order.
- The backlog's account channel would replace following each order apart; it is not needed for one or two orders.
