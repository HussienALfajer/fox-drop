# D.23d The order's movements

Status: Planned · Tier: T2 · Branch: `feat/order-movements`
Spec: CU U58, §11.1; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md#how-the-fox-moves); [performance](../performance/customer-app.md) · Definition of done: CU §19 item 16 (the screen), with D.23b and D.23c

## Goal

One street carries the order from the kitchen to the door: it gets smaller when the restaurant accepts, moves a step at each stage, slides off the map when the food leaves, and comes back at the customer's own door.

## Plan

The approved drawing is `.claude/state/order/` (owner, 2026-12-30), on the owner's machine only, so this slice is built **locally**. Its movements are `MOVES` in `src/page.js` (`moves.mjs`); the two of the captain on the map are D.23a's.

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
9. **Measured on the owner's phone,** once, on the slice's last build (`scripts/smoothness/flows.mjs`, a flow `order`): each change of scene, the map opened and closed, scrolling with the captain riding, the receipt, the ring. The map is the real one (`MAP_STYLE_URL`), so the still map of checkout is seen in the same build (backlog, D.22b).
10. **Docs:** the brand's README, `docs/performance/customer-app.md`, `docs/code`.

Size (workflow §3.1): 90 to 120 minutes and two compactions, measured against D.22d (80 minutes, two) and D.20c (100, two). Apart from D.23b and D.23c for reason 4, as D.22d was from D.22c.

Files:

- `apps/customer/lib/src`: `orders/order_head.dart`, `orders/order_sent.dart`, `orders/order_screen.dart`, `orders/captain_map.dart`, `orders/captain_card.dart`, `orders/money_part.dart`, `orders/order_receipt.dart`, `orders/order_notices.dart`, `orders/order_end.dart`, `orders/rating_part.dart`, `orders/door_ring.dart`, `fox/order_fox.dart`.
- `scripts/smoothness`: `flows.mjs`, `answers.mjs`, `smoothness.test.mjs`.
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

Checkpoints: the head; the words and the parts; the map and the ring; the end; films; the phone; docs and evidence.

## Stopped at

Not started.

## Evidence

## Before deploying

New staging APKs of the customer app.

## To check on staging

On a phone: a whole order from «تأكيد الطلب» to the stars without leaving the screen; the same with the phone's reduced motion on.

## Notes for the next session

- After D.23a and D.23c.
- When the owner has accepted the order's screen on a phone, ask about deleting `.claude/state/order/` with the folders it is drawn over.
