# D.22d The checkout's movements, and the order that is sent

Status: Planned · Tier: T2 · Branch: `feat/checkout-movements`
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

Opening and going back, the parts and what is missing are built and tested. Next: the sent order (`orders/order_sent.dart`, `test/order_sent_test.dart` not committed yet).

## Evidence

- `node scripts/verify.mjs --changed`: —
- Took: —
- Review: —

## Before deploying

New staging APKs of the customer app.

## To check on staging

On a phone: a whole order from the cart to the fox with the receipt, and the restaurant accepts it; the same with the phone's reduced motion on.

## Notes for the next session

- After D.22c.
- Pages that open from a card are late on the phone (backlog, D.19d): checkout's numbers go beside theirs, and the cause stays that item's.
- When the owner has accepted checkout on a phone, ask about deleting `.claude/state/checkout/` with `cart/`, `restaurant/` and `home/`, which it is drawn over.
