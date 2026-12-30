# D.22c The checkout's screen

Status: Done · Tier: T1 (tricky logic: effort high) · Branch: `feat/checkout-screen`
Spec: CU U50, U52 to U56, §5.5, §10.2 to §10.7, Appendices B and C; [design method](../process/design-method.md) §4, §5 · Definition of done: CU §19 items 12 to 15 and 26 (checkout)

## Goal

The customer sees the receipt, applies a code, says which money they will pay with and how much they will have, and one button always leads to the next thing: the order, or what stops it. The screen is whole and still: its movements and the sent scene are [D.22d](D.22d-checkout-movements.md).

## Plan

The approved drawing is `.claude/state/checkout/` (owner, 2026-12-30), on the owner's machine only, so this slice is built **locally**. Its states are the names in `src/data.js`: every one but `pSent` and those of D.22b.

1. **What checkout says** (`checkout/checkout_tells.dart`, new, pure): from the cart, the quote, the place, the form, the sending and what is in sight, one answer: the card, the words over the button, the button's word and what it does. In the drawing's order:
   1. no connection, or the sum failed;
   2. the whole order is stopped, with the cart's own words (`blockOf` of `cart_tells.dart`);
   3. the account; the position worse than 100 m; the place not found; each line that waits; the maximum or the minimum, only when nothing before it stands; the code;
   4. what came of the last sending.
   - One reason is the card with its action on the button. Two or more are one card that counts them, each with its own small button. Scrolled away, the card is short over the button, and the button is «راجعها».
   - Under the minimum it is the cart's own card (`fox_card.dart`) with its bar.
   - «موقع المكتب» opens the office's sheet with what is owed; «تواصل مع الدعم» is there only when the platform has a number. A blocked account by dues has both.
   - A problem the app does not know yet stops the order with a general text, never silently.
2. **The code** (`checkout/coupon.dart`, `checkout/codes_sheet.dart`, new): one piece for a guest, nothing yet, a suggestion, applied, refused and under its minimum; its sheet has the field and «الأكواد المتاحة لك».
   - A typed code is asked about before it is applied: a quote with it, whose refusal stands under the field while the sheet stays open. Only an accepted one goes into the cart. No answer says so there, and is not a refusal.
   - Replacing one asks first (§10.4). A guest is led to the sign-in, and comes back here.
3. **The receipt** (`checkout/checkout_receipt.dart`, new, with the paper, the tear and the struck amount of `cart_receipt.dart`): what the order is made of, closed at first; the money lines of §10.3; the total; the warning of a code larger than the items.
4. **«سأدفع بـ» and «كم سيكون معك؟»** (`checkout/pay_part.dart`, `checkout/pay_with.dart`, new; the second pure):
   - A row for each accepted currency with the total in it, from the quote's equivalents, never counted on the phone, and «لم أحدد». With one currency there is no question of which.
   - Then the sums: the exact amount, and up to four round ones over it, made of the notes of that currency: 50, 100, 200 TRY; 5, 10, 20, 50, 100 USD; 50, 100, 200, 500 SYP, the new pound. A currency the app has no notes for has the exact amount alone. Integer minor units throughout.
   - The currency is remembered on the device as today; the amount is not, since it belongs to this order. It is let go when the currency changes or the total passes it, and it is not asked when nothing is due.
   - It is sent as `payWith` with its `payIn`, also with one currency only.
5. **The foot** (`checkout/checkout_foot.dart`, new, with the pieces of `cart_foot.dart`): the button with the total, and over it where the order goes and when, how it is paid, or that a guest's number comes next.
6. **Sending** (`checkout/place_order.dart`):
   - While it is sent nothing can be changed, and leaving does not cancel it; slow, it says so.
   - **No answer:** the command is kept on the device before it goes (U22), as it is sent, and «إعادة المحاولة» sends that very one with its key, whatever the quote became since. Today a new quote gives it a new key, and with it a second order. Until it is settled the page shows it and cannot be changed, also when it is opened again. Only an answer to that command settles it: its order, or a refusal, which proves it was not placed. «طلباتي» is there to look, and settles nothing: no order there carries the key, and one that is missing may still arrive. After 24 hours the server has forgotten the key, so the command is let go with the cart, never sent again. When the kept one turns out placed and the cart was changed since, the changed cart stays.
   - **The amount changed:** nothing was sent; the card says which part changed, from the two quotes, the old fee struck through, and the button confirms the new one.
   - **Only prices changed:** the card tells them, they are taken into the cart, and «تأكيد الطلب» is the consent (Q10). With any other problem beside them, each line keeps its own «موافق».
   - **Saving the address failed:** again, or «أرسل من دون حفظ». **A field of the address refused:** the answer names it (`errors[].path`, which `AuthRefusal` does not read today), and «إكمال العنوان» leads to it. The place is outside the zones now, or its address was deleted on another phone: «تغيير العنوان». Any other refusal has the general text.
   - **The cart's 24 hours** pass while checkout is open: the cart's own page for it.
7. **The notification permission** at the first order is a sheet with a sample (`checkout/bell_sheet.dart`, new).
8. **What goes:** `checkout/quote_widgets.dart` and the parts of `problems.dart` that nothing reads any more; the unstyled rest of `checkout_screen.dart`.
9. **Two icons,** `cash` and `ticket`. `FoxChip` as one of several for the sums.
10. **Pictures:** each state is a test of `checkout_layout_test.dart` that ends with `picture`; `local-run.mjs pictures checkout`.
11. **Docs:** `docs/brand/icons.md`, the brand's README (the heads in checkout), `docs/code`, CU-12 to CU-15 and CU-26 in the checklist.

The phone: one short walk on the finished screen, and no measuring, since D.22d measures it whole.

Size (workflow §3.1): 110 to 150 minutes and three compactions, measured against D.20b (75 minutes, three, with 44 states) and D.19c (130, four): 55 states here, and the sending. At a third compaction with building still left it stops at its green checkpoint, and points 6 and 7 are what can wait.

Files:

- `apps/customer/lib/src`: `checkout/checkout_tells.dart`, `checkout/coupon.dart`, `checkout/codes_sheet.dart`, `checkout/checkout_receipt.dart`, `checkout/pay_part.dart`, `checkout/pay_with.dart`, `checkout/checkout_foot.dart`, `checkout/bell_sheet.dart` (eight new), `checkout/checkout_screen.dart`, `checkout/place_order.dart`, `checkout/quote.dart`, `checkout/problems.dart`, `checkout/codes.dart`, `checkout/quote_widgets.dart` (removed), `cart/cart_tells.dart`, `cart/cart_receipt.dart`, `cart/cart_foot.dart`, `cart/fox_card.dart`, `orders/my_orders.dart`, `account/office_sheet.dart`.
- `packages/core_ui`: `lib/src/icons.dart`, `lib/src/chip.dart`, their tests and cases.
- Strings and checks: `app_ar.arb`; `scripts/raw-values.mjs` (`checkout/` whole); `scripts/smoothness/answers.mjs`, `scripts/smoothness/smoothness.test.mjs`.
- `apps/customer/test`: `checkout_tells_test.dart`, `pay_with_test.dart`, `checkout_screen_test.dart`, `checkout_layout_test.dart`, `place_order_test.dart` (five new), `checkout_test.dart`, `fixtures.dart`.
- Docs: those of point 11.

Tests written first:

- **What it says:** every state alone; every pair of neighbours in the order of point 1; two, three and ten at once; each scrolled away; a problem the app does not know.
- **Every row of §10.6 and of Appendix C's two tables** refuses with its own text and action, and «تأكيد الطلب» sends nothing.
- **The code:** each refusal under the field, with the cart's code untouched; no answer; lower case and spaces; the same code again; replacing, and not; a suggestion never applied by itself; one that stopped between the quote and the confirmation; a guest.
- **The sums** (with examples and random totals): each above what is due, at most four, none twice, in order; exactly on a round sum; a total above the largest note; the rounding of each currency; a currency without notes; the amount let go when a code lowers the total or the fee raises it over it.
- **What is sent:** the currency with its amount, one currency, «لم أحدد», the exact amount.
- **Sending, one order at most:** no answer, then the retry with the same key and the same body after a new quote, after leaving and coming back, after the app was closed and opened, after the cart changed, after the sign-in was renewed; «طلباتي» without the order unlocks nothing; at 24 hours it is let go, never sent; pressed twice; the answer that comes after the page was left.
- **Changed at the confirmation:** the fee, the rates, a price alone, a price with a gone item; the old and the new are the two quotes'.
- **Failures of the address:** each of point 6.
- **24 hours** that pass while it is open, and while it is sent.
- **Layout and a screen reader:** as D.22b, with four-digit amounts, long amounts in pounds and a restaurant's long name.

Checkpoints: what it says; the receipt and the money; the sums; the code; the foot; sending; the sheet of the permission; what goes; pictures; the phone; docs and evidence.

## Stopped at

Done, but for the walk on the phone, which D.22d does.

## Evidence

2026-12-30, on the owner's machine.

- **The check** (`node scripts/verify.mjs --changed`): passed, 3 min 28 s; the customer app's tests 2133 of 2133. Its first run failed on one test, `last_place_test.dart`: its server gave no sum, and a sum that failed is now said before a loose position. The test's server answers now; what it expects did not change.
- **Not walked on a phone:** none was connected, and the owner chose to go on without one. The profile build was made and not installed. What to look at is in the backlog, for D.22d's walk.
- **Pictures:** 312 (`local-run.mjs pictures checkout`), compared with the drawing. The critic, one round, eight findings, none blocking. Six fixed: an amount parted from its sign, a refused field not marked, «دقة موقعك 180 م» alone in a list, a drawing's state with impossible amounts, small words in a large text, the title of an expired cart. The hour of a block is in the backlog. The white mark of the notification's sample by night stays: the logo is ivory on a dark ground (`FoxMark`).
- **Review:** `reviewer` (medium), three rounds. One blocking: an account that signed out while its order was on the way left a full cart with nothing that says it was sent, so it could go twice. Fixed with nine others, in `place_order_once_test.dart`; the tests of the two worst were seen to fail without their fix. Two are left, in the backlog: a retry that meets its own first request, on the server, and a phone's clock that is put right between two openings.
- Took: about 95 minutes; 6 compactions, twice the three that were planned.
- **Beyond the files of the plan:** `checkout_card.dart`, `address_form.dart` and `address_card.dart`, `FoxTextField.latin`, `FoxOption`'s price that shrinks, `badNoteOn(over:)`, `place_order_once_test.dart`.

## Before deploying

The server of D.22a first. New staging APKs of the customer and captain apps.

## To check on staging

On a phone, by day and by night: apply the suggested code and a wrong one; choose the dollar and what you will have, and read the change in the captain app and the panel; change the delivery fee in the panel and confirm; close the restaurant; press «تأكيد الطلب» in airplane mode, then retry with the connection back: one order.

## Notes for the next session

- After D.22b.
- `pInvalid` of the drawing shows a saved address as incomplete. The server reads a saved address itself and never answers so; the state is for the fields of one that is not saved.
- The notes of the lira and the dollar are the drawing's. The pound's are the new pound's (owner, 2026-12-30): the drawing had the old pound's 5000, 10000 and 50000, which are out of use since July 2026, so its amounts in pounds are not copied. They are data of the app: other notes are one line.
