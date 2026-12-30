# D.22d The checkout's movements, and the order that is sent

Status: Done · Tier: T2 · Branch: `feat/checkout-movements`
Spec: CU U50, U57, §10.7, §11.1; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md#how-the-fox-moves); [performance](../performance/customer-app.md) · Definition of done: CU §19 items 13 and 15 (checkout), with D.22c

## Goal

Checkout opens out of the cart's button, its parts open and close instead of jumping, and a sent order goes up as a receipt into the fox's hand on the order's own screen.

## Plan

The approved drawing is `.claude/state/checkout/` (owner, 2026-12-30), on the owner's machine only, so this slice is built **locally**. Its movements are `MOVES` in `src/page.js` (`moves.mjs`).

1. **Opening and going back** (`router.dart`, `cart/cart_foot.dart`, `checkout/checkout_foot.dart`): the page grows out of the cart's button, which stays in its place and changes its word and its amount (`openedPage`, `TravelsFrom`, `TravelsTo`, as the cart does). «تعديل السلة» goes back the same way.
2. **Its parts:** the card of what stops the order, the form, its hidden fields, the note, the code, what the order is made of, the sums: each opens or closes with what is under it. The amounts roll (`RollingDigits`), on the receipt, the rows of the currencies and the button.
3. **What is missing** answers: the page glides to the first field, and the wrong ones shake once; «راجعها» glides to the card.
4. **Sent** (`orders/order_sent.dart`, new, `orders/order_screen.dart`): the head of the order's own screen while the order is `placed`: the evening town, the `waiting` fox (`OrderFox`), «أرسلنا طلبك إلى {المطعم}», the estimate and the five steps. The receipt leaves the button and lands in his hand. Opened any other way, the head is there at once.
   - Under it the screen stays today's, unstyled, with everything it does: its drawing is a later one. From `accepted` on, the head is today's too.
   - «رجوع» goes to the restaurant, or to the home when the cart was opened from it, never to checkout.
5. **Reduced motion:** every end state at once.
6. **Films** (`checkout_layout_test.dart`, `film`): each movement of `MOVES`, and going back begun midway, looked at beside the drawing's own frames.
7. **Measured on the owner's phone,** once, on the slice's last build (`scripts/smoothness/flows.mjs`, a flow `checkout`): opening, going back, scrolling past the map, the code, a currency, the form, sending. With it the rest of D.22c's walk: by day, no connection, a changed fee.
8. **Docs:** the brand's README, `docs/performance/customer-app.md`, `docs/code`, CU §11.1.

Size (workflow §3.1): 90 to 120 minutes and two compactions, measured against D.20c (about 100 minutes, two). Apart from D.22c for §3.1's fourth reason, as D.20c was from D.20b.

Files:

- `apps/customer/lib/src`: `orders/order_sent.dart` (new), `orders/order_screen.dart`, `router.dart`, `cart/cart_foot.dart`, `cart/cart_screen.dart`, `checkout/checkout_screen.dart`, `checkout/checkout_foot.dart`, `checkout/checkout_receipt.dart`, `checkout/address_card.dart`, `checkout/address_form.dart`, `checkout/note_part.dart`, `checkout/coupon.dart`, `checkout/pay_part.dart`, `home/opening.dart`.
- `scripts/smoothness/flows.mjs`, `scripts/smoothness/answers.mjs`, `scripts/smoothness/smoothness.test.mjs`; `app_ar.arb`.
- `apps/customer/test`: `checkout_moves_test.dart`, `order_sent_test.dart` (two new), `checkout_layout_test.dart`, `opening_test.dart`, `orders_test.dart`.
- Docs: those of point 8.

Tests written first:

- Each movement of `MOVES` at 0, 35, 70 and 100%.
- The way back begun midway through the opening; the cart emptied or expired meanwhile; checkout opened again after the sign-in, with no button to grow from.
- A second change while the first still moves; a part that opens while the keyboard rises.
- The digits never rest on an amount that is neither the old nor the new one.
- **Sent:** the answer that comes while the page is left; the restaurant that accepts while the receipt is on its way; the order opened from the home, from a push and after a restart; one back from it; everything today's order screen does, still there under the head.
- Everything still with reduced motion.

Checkpoints: opening and going back; the parts; what is missing; sent; films; the phone; docs and evidence.

## Stopped at

Built and reviewed. The walk of point 7 is closed (Evidence).

## Evidence

- `node scripts/verify.mjs --changed`: passed, 3 min 29 s, on the review's fixes. After it only one assertion, the measuring flows and docs changed; their own tests pass.
- Films: ten movements in `checkout_layout_test.dart`, and twelve pictures of the head. They showed two faults, both fixed: the address form opened and closed again on each visit, and an amount that rolled in stood in the middle of its place.
- Critique: five findings, all fixed. The first words of the two feet lay on each other; the line over the button was cut; the button jumped when something stopped the order; an estimate read the other way round in checkout; it broke inside in a large text.
- Review: two rounds. One blocking finding: on a slow connection an order could go with an address written for another place, unseen. It is fixed, with a test that fails without the fix. Three others are fixed too.
- The locked tests were corrected twice by the owner's word: one key of a made-up order, and 0.01 of a pixel allowed for the button's place.
- Took: about 80 minutes of work (18:12 to 19:45, without the waits for the owner), two compactions.

Measured on the owner's Galaxy A56, by night, three rounds, on the last build; `checkoutform` on the build before the review's fixes, by a guest:

| Step                     | Frames | Build p99 / max (ms) | Raster p99 / max (ms) | Late  | Result         |
| ------------------------ | ------ | -------------------- | --------------------- | ----- | -------------- |
| `checkout/open`          | 184    | 19.5 / 19.5          | 13.2 / 13.8           | 22.3% | **hitches**    |
| `checkout/scroll`        | 1059   | 3.2 / 5.5            | 11.2 / 23.2           | 1.3%  | one slow frame |
| `checkout/code`          | 265    | 7.1 / 8.8            | 5.0 / 5.4             | 0.4%  | smooth         |
| `checkout/code-off`      | 209    | 9.5 / 12.5           | 6.7 / 6.8             | 1.4%  | smooth         |
| `checkout/currency`      | 266    | 11.0 / 17.2          | 5.9 / 8.5             | 1.1%  | one slow frame |
| `checkout/currency-off`  | 267    | 7.2 / 10.9           | 5.2 / 6.1             | 0.7%  | smooth         |
| `checkout/close`         | 231    | 20.8 / 22.3          | 11.4 / 11.5           | 7.4%  | **hitches**    |
| `checkout/close-cart`    | 241    | 10.5 / 14.6          | 8.9 / 9.2             | 2.9%  | smooth         |
| `checkoutform/recipient` | 213    | 11.7 / 12.4          | 3.9 / 4.1             | 1.9%  | smooth         |
| `checkoutform/missing`   | 341    | 10.3 / 20.8          | 7.0 / 8.6             | 2.1%  | one slow frame |
| `sent/send`              | 703    | 6.2 / 12.0           | 8.2 / 9.7             | 1.7%  | smooth         |
| `sent/scroll`            | 1091   | 2.7 / 5.0            | 19.5 / 24.6           | 1.9%  | one slow frame |
| `sent/close`             | 117    | 8.0 / 8.1            | 4.1 / 4.2             | 0.0%  | smooth         |

- **The opening and the way back are over the target,** and stay the backlog's item (D.19d): four more rounds gave 20% and 5%. Frame by frame, the first builds the whole page (11 to 22 ms), and those after it wait for their turn and count a little over 8.33 ms; once the frame is wide open every frame takes 3 to 5 ms.
- `sent/scroll`: long lists of the unstyled screen under the drawing of the head; one frame in fifty.
- **No map was drawn:** a profile build that asks the local server has no map style, so `checkout/scroll` passed plain ground.
- **The walk,** closed on the evening of 2026-12-30 on the owner's Galaxy A56, by night and by day, on a build with the real map style:
  - The keyboard: the street, the landmark, the note and the code's sheet stay above it.
  - An order cut on its way says «لم يصلنا رد، وربما وصل طلبك» after 20 s; «إعادة المحاولة» sends the same body with the same key. One cut hours earlier was still kept after the app's restart, and was sent the same way.
  - A fee that changed at the sending: nothing is sent, the note and the receipt show both fees, and the next press sends.
  - The still map comes in under a second, by night in the night's colours. **One fault:** without a connection it stayed empty until the page was opened again, 32 s after the network was back. It is made anew now (`docs/code/packages/core_maps.md`), and on the final build it came back by itself, about 30 s after the network.

## Before deploying

New staging APKs of the customer app.

## To check on staging

On a phone: a whole order from the cart to the fox with the receipt, and the restaurant accepts it; the same with the phone's reduced motion on.

## Notes for the next session

- After D.22c.
- Pages that open from a card are late on the phone (backlog, D.19d): checkout's numbers go beside theirs, and the cause stays that item's.
- When the owner has accepted checkout on a phone, ask about deleting `.claude/state/checkout/` with `cart/`, `restaurant/` and `home/`, which it is drawn over.
