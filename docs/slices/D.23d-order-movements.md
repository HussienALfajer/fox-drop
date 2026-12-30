# D.23d The order's movements

Status: Planned · Tier: T2 · Branch: `feat/order-movements`
Spec: CU U58, §11.1; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md#how-the-fox-moves); [performance](../performance/customer-app.md) · Definition of done: CU §19 item 16 (the screen), with D.23b and D.23c

## Goal

One street carries the order from the kitchen to the door: it gets smaller when the restaurant accepts, moves a step at each stage, slides off the map when the food leaves, and comes back at the customer's own door.

## Plan

The approved drawing is `.claude/state/order/` (owner, 2026-12-30), on the owner's machine only, so this slice is built **locally**. Its movements are `MOVES` in `src/page.js` (`moves.mjs`); the two of the captain on the map are D.23a's.

**First, the unknown** (about 20 minutes, and a build of what is merged): the first part of "The phone's list" below, on the owner's phone, before anything here is built. The captain who rides for it is a command of `local-run.mjs`, which sends the way of `tour` in real time.

- If the fox slides against the street: while a finger is on the map he is drawn by the map itself, as an image of a symbol layer, and by the widget when it is still. Only `ride_map.dart`, `captain_map.dart` and `rider.dart` change. If that is not enough either, stop and ask the owner.

1. **The head goes from scene to scene** (`orders/order_head.dart`): the sent scene shrinks into the street; the street moves on by one place; it slides off the map, and comes back over it at the door; an end takes the middle. One value drives the height, the fox, the sun and the town, from where they are, so a second change while the first still moves does not jump.
   - The map is made while the street still covers it, and the street leaves only when it is drawn.
   - A receipt that is still on its way (`order_sent.dart`) lands first.
2. **The words:** the time's digits roll (`RollingDigits`); a new title comes in as the old one leaves; the step fills.
3. **The parts under them** open and close with what is below: a notice that comes or leaves, the captain's card, the money, the receipt, the address's help.
4. **The map opens** over the screen and closes, from where it is.
5. **The ring** comes up, and leaves to the order.
6. **Delivered:** the fox jumps once, and the stars come one after another. A touch on the fox: his hop.
7. **Reduced motion:** every end state at once.
8. **Films** (`order_layout_test.dart`, `film`): each movement of `MOVES`, and two begun midway, looked at beside the drawing's own frames.
9. **On the owner's phone,** on the slice's last build: the walk through "The phone's list" of all four slices, and the measuring (`scripts/smoothness/flows.mjs`; the target is that of `docs/performance/customer-app.md`). A flow `order`: each change of scene, the map opened and closed, scrolling with the captain riding, the receipt, the ring. A flow `ride`: two minutes of riding, the drag, the opening. The map is the real one (`MAP_STYLE_URL`), so the still map of checkout is seen in the same build.
10. **Docs:** the brand's README, `docs/performance/customer-app.md`, `docs/code`.

Size (workflow §3.1): 140 to 180 minutes and three compactions: 90 to 120 as measured against D.22d (80 minutes, two) and D.20c (100, two), and about 50 for the phone of the three slices before it (the trial, a second build, their walk). Apart from D.23b and D.23c for reason 4, as D.22d was from D.22c. At a third compaction with building still left it stops at its green checkpoint, and point 6 is what can wait.

Files:

- `apps/customer/lib/src`: `orders/order_head.dart`, `orders/order_sent.dart`, `orders/order_screen.dart`, `orders/captain_map.dart`, `orders/captain_card.dart`, `orders/money_part.dart`, `orders/order_receipt.dart`, `orders/order_notices.dart`, `orders/order_end.dart`, `orders/rating_part.dart`, `orders/door_ring.dart`, `fox/order_fox.dart`.
- `apps/customer/lib/src/orders/rider.dart` and `packages/core_maps/lib/src/ride_map.dart`, if the trial asks for it.
- `scripts`: `local-run.mjs` (a captain who rides); `smoothness/flows.mjs`, `smoothness/answers.mjs`, `smoothness/smoothness.test.mjs`.
- `apps/customer/test`: `order_moves_test.dart` (new), `order_layout_test.dart`, `order_sent_test.dart`.
- Docs: those of point 10.

Tests written first:

- Each movement of `MOVES` at 0, 35, 70 and 100%.
- Two changes at once, and one that comes midway: accepted and at once ready; picked up while the head still shrinks; cancelled while the map opens; delivered under the ring.
- An order that skipped stages while the phone slept goes to its scene in one movement, not through each.
- The list keeps what the customer reads in its place while the head changes its height.
- The map that is slow to be drawn, and one that never is: the street stays.
- The digits never rest on a time that is neither the old nor the new one.
- Everything still with reduced motion, in the background and under another screen.

Checkpoints: the unknown on the phone; the head; the words and the parts; the map and the ring; the end; films; the phone; docs and evidence.

## The phone's list

Of all four slices (workflow §5). Each slice adds what its building shows; what was seen is written beside each point.

**Unknown, tried first:**

- The map dragged and pinched, open: the fox does not slide against the street (D.23a, point 1).
- The app's own map by day and by night, its names and signs, on the order and on the still map of checkout (D.23a; [how it comes back](../code/packages/core_maps.md)).
- The open map drags and pinches with him riding: `Ride.sight` runs on each frame, its cost on a cheap phone is unknown (D.23a).
- The map open or closed while its size changes at once: the platform's view follows without a blank or a stretched picture (D.23a).
- The phone's theme changed while the map is open: the lines come back in the new colours (D.23a).
- The names of the streets and places give way to the fox, the pin, the buttons and «آخر موقع قبل …» (D.23a).
- A ride along `tour`: the numbers of D.23a's points 4 and 6 (30 s, 40 m, 12 m, 80 m).

**The walk, on the last build, by day and by night:**

- D.23a: an order after its pickup with a captain who rides; the map opened, dragged and closed, also by the phone's back; the captain's phone in airplane mode for three minutes; a captain with a car.
- D.23b: one order from the sending to the door, the restaurant and the captain moved from the panel; the time moved once; the amount lowered; the connection cut on the way.
- D.23c: an order cancelled; the restaurant accepts while the sheet of cancelling is open, with the phone's keyboard over «سبب آخر»; the ring, answered «أنا قادم»; an order delivered and rated with one star touched; an order refused for a missing item, then «اطلب بدون الأصناف غير المتوفرة».
- D.23d: a whole order from «تأكيد الطلب» to the stars without leaving the screen; the same with the phone's reduced motion on.

## Stopped at

Not started.

## Evidence

## Before deploying

New staging APKs of the customer app.

## To check on staging

The owner's own try of the whole screen: the walk of "The phone's list".

## Notes for the next session

- After D.23a and D.23c.
- When the owner has accepted the order's screen on a phone, ask about deleting `.claude/state/order/` with the folders it is drawn over.
