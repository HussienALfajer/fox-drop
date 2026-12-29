# D.20b The cart's screen

Status: Done · Tier: T1 · Branch: `feat/cart-screen`
Spec: CU §9.2, §9.4, §10.1, §10.2, §10.6, Appendices B and C; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md#how-the-fox-moves); [performance](../performance/customer-app.md) · Definition of done: CU §19 items 11 and 12 (the cart)

## Goal

A customer sees what is in the cart and what it will cost, and one button always leads to the next thing: on to checkout, or to what stops the order. The screen is whole and still: its movements are [D.20c](D.20c-cart-movements.md).

## Plan

The approved drawing is `.claude/state/cart/` (owner, 2026-12-29), on the owner's machine only, so this slice is built **locally**. Its `README.md` holds the decisions, the words and the reasons; its states are the names in `src/data.js`, all of them here. `today/today_test.dart` proves six of today's faults: it is where the red phase starts.

**What it needs first:** the scene `expired` («انتهت صلاحية سلتك»): its picture `fox/expired.png` was approved with the drawing and is made a vector with Figma's Vectorize, as D.19c did with `gone`, with the owner's yes for Figma for this drawing only (2026-12-29). `empty-cart` is in `docs/brand/` and joins the app's scenes.

1. **What the cart says** (`cart/cart_tells.dart`, new, pure): from the cart, the quote and the place, one answer: the fox's face, the sentence, the bar's two marks, the button's word and what it does. The first that holds, in the drawing's order:
   1. the restaurant is gone (404): a page of its own;
   2. the whole order is stopped: the emergency stop, the platform's hours, the restaurant's state, not delivered here, what cannot be priced, no captain near;
   3. no connection, or the sum failed; then no place chosen;
   4. lines that wait for a decision; the maximum; the minimum; what is left to free delivery; free delivery reached; nothing to say, and then no card.
   - Account problems and a refused code are checkout's: here they say nothing and «متابعة» stays on (owner, 2026-12-29).
   - `rates_unavailable` keeps Appendix C's text and «إعادة المحاولة», an update or maintenance its own text with the button off; the drawing has neither.
2. **The quote** (`checkout/quote.dart`):
   - It carries the cart it was asked for, so a problem's line is found by that cart's `CartLine.key` also after a failed read. Checkout uses it the same way.
   - The cart asks without the code, so its total is the one before the discount, rounded by the server. It asks again when the lines or the place change, not for a code or «سأدفع بـ», and once for quick presses.
   - Between a press and the answer the amounts are counted on the phone, in minor units, from the last answer's fee and limits (`cart/cart_sum.dart`, new, pure), without the lines that wait. When the last answer had a rounding, the total waits for the server.
3. **The lines** (`cart/cart_line.dart`, new): the menu's row with its choices, its note and «{السعر} للواحد» above 1; the orange counter; «تعديل» with a pencil; the red bin above 1. A gone item is faded without a price.
   - Under its own line: «{الصنف} لم يعد متوفراً» with «حذف»; «{الخيار} لم يعد متوفراً» with «اختر غيره», named from the quote's `optionIds`; the new price with «موافق»; «الحد 20 للصنف الواحد». For choices that no longer fit the item's rules (`options_invalid`): «تغيّرت خيارات {الصنف}» with «تعديل», a wording that is not in the drawing.
   - The photo or the name opens the item on that line, for reading when it is gone or the restaurant takes no orders. While the order is stopped «+» and «تعديل» are off, «−» and removing stay.
   - A gone required choice opens the item's page with that group marked and in sight (`item/item_screen.dart`).
4. **Removing:** at once, with «تراجع» in the line's place for 6 seconds; the last line's stays until the customer leaves. `CartController` gives the line back at its place, with the restaurant and the code of a cart that was emptied; a line added again meanwhile is joined.
5. **The receipt** (`cart/cart_receipt.dart`, new): the items' value with the pieces it covers, the delivery (the old fee struck through beside «مجاني»), the total. «تقريب» only when it is not 0, as in checkout, so that the rows add up (not in the drawing). The notes for lines that wait and for a code.
6. **The foot** (`cart/cart_foot.dart`, new): the button with its count and amount, or its word alone; what the amount includes over it; the fox's card there once it is scrolled away. The page always keeps room for it.
   - «أضف أصنافاً» goes back to the restaurant's page when it is the one under the cart, else opens it. «تغيير العنوان» and «تحديد المكان» open the place's panel (D.18c). «مطاعم أخرى» is the home.
7. **Without lines** (`cart/cart_bare.dart`, new): empty, expired, the restaurant gone. The cart also ends by itself when its 24 hours pass while it is open: the timer moves out of `home/dock.dart` to `cart/cart_expiry.dart` (new).
8. **The fox's card** (`cart/fox_card.dart`, new, for the top and over the button): his face, his sentence and the bar's marks, from point 1. «راجع» and «تعديل السلة» bring the first line that waits, or the counters, in sight. Every change here is at once: D.20c moves it.
9. **Pictures:** each state of the drawing is a test of `cart_layout_test.dart` that ends with `picture`, written first; `local-run.mjs pictures cart` draws them for the session and the `critic`.
10. **Spec, in the same pull request:** CU §2 with the owner's decisions of 2026-12-29 (the next free subsection and U number: D.21 took §2.8 and U42 to U44); §9.2, §10.1, §10.2, Appendices B and C as the drawing's README lists them; `design-method.md` (the counter in the cart joins the orange exception); the brand's README (the scene); CU-11 and CU-12 in the checklist; `docs/code`.

The phone: one short walk on the finished screen, and no measuring, since D.20c changes how it opens and moves and measures it whole.

Size (workflow §3.1): 110 to 140 minutes and two or three compactions, measured against D.19c (130 minutes, four) and D.19d (145, three). The screen and its movements are two slices again (owner, 2026-12-29).

Files:

- The drawing: `docs/brand/character/scenes/fox-scene-expired.svg` (new), `scripts/fox-layers.mjs`, `apps/customer/lib/src/fox/fox_scene.dart`, `packages/core_ui/widgetbook/lib/fox.dart`, `apps/customer/test/fox_test.dart`.
- `apps/customer/lib/src`: `cart/cart_tells.dart`, `cart/cart_sum.dart`, `cart/cart_line.dart`, `cart/cart_receipt.dart`, `cart/cart_foot.dart`, `cart/cart_bare.dart`, `cart/cart_expiry.dart`, `cart/fox_card.dart` (eight new), `cart/cart_screen.dart`, `cart/cart.dart`, `checkout/quote.dart`, `checkout/problems.dart`, `checkout/quote_widgets.dart`, `checkout/checkout_screen.dart`, `checkout/place_order.dart`, `scenery/order_pill.dart`, `emergency_stop.dart`, `item/item_screen.dart`, `home/dock.dart`, `router.dart`.
- Strings and checks: `app_ar.arb`; `scripts/raw-values.mjs` (`cart/` joins the designed); `scripts/smoothness/answers.mjs` (the quote, for `local-run.mjs window`), `scripts/smoothness/smoothness.test.mjs`.
- `apps/customer/test`: `cart_tells_test.dart`, `cart_sum_test.dart`, `cart_screen_test.dart`, `cart_layout_test.dart` (four new), `cart_test.dart`, `cart_store_test.dart`, `checkout_test.dart`, `item_screen_test.dart`, `dock_test.dart`, `fixtures.dart`.
- Docs: those of the spec's point.

Tests written first:

- **Today's faults,** from `today_test.dart`: «حذف» after a failed quote takes its own line; «متابعة» does not work with the restaurant closed or every item gone; the total shows; a gone choice is not a gone item; a removed restaurant has its page; nothing toward free delivery where the delivery is free already.
- **What it says:** every state alone; every pair of neighbours in the order of point 1, the stronger first; account problems and a refused code say nothing; one unit under, at and over the minimum, the maximum and the free delivery; no threshold; free always.
- **The amounts:** the phone's count equals the server's for the same lines (examples shared with `quote.test.ts`); past the free delivery and back; a line that waits is in neither the value nor the count; a rounding; a code; two currencies.
- **The button,** in each state: its word, whether it is on, and where it leads, from the restaurant's page and from the home.
- **Deciding:** «موافق», «حذف» and «اختر غيره», one after another until «متابعة»; the item left without choosing keeps the notice; a new problem that comes while the item is open.
- **Removing and «تراجع»:** in the middle, the last one, two in a row, after 6 seconds, after the same item was added again; the code comes back; the phone that cannot keep it.
- **Quick presses:** all counted, one quote asked, a late answer to an old cart never shown.
- **24 hours:** they pass while the cart is open, in the background, and during «تراجع».
- **CU-9:** in every stopped state nothing can be added from the cart or from an item opened from it.
- **Layout:** each state of the drawing at 390×844 and 360×640, at 100% and at 130% with Android's own table, with long names and four-digit amounts: nothing overflows or is cut, every target is 48, the total is never covered at the page's end.
- **A screen reader:** each line, the counter, the button with its whole meaning, and what was removed.

Checkpoints: the quote and its cart; what the cart says and the amounts; the lines; removing; the receipt, the card and the foot; without lines and the drawing; the item's page; pictures; the phone; spec and evidence.

## Stopped at

Done.

## Evidence

- **Red phase:** 106 passed and 144 failed, each for something that was not there yet.
- **Tests of the cart:** `cart_sum`, `cart_tells`, `cart_screen`, `cart_layout` (44 states by day, by night and at 360×640 with 130% text) and `cart_after_change`; all pass, with their neighbours (the store, checkout, the dock, the item's page).
- **One locked test corrected** with the owner's yes (2026-12-29): «one line after another, until «متابعة»» gave the fake server one answer, about three lines, for a cart that had two left. It has a second answer now; no expectation changed.
- **Pictures:** `node scripts/local-run.mjs pictures cart`: 132 pictures in 36 to 39 s, compared with the drawing. The `critic` had five findings: four fixed, the fifth («تعديل السلة» with the counters already in sight) is D.20c's.
- **Review** (`reviewer`, T1, three rounds): 3 should-fix and 4 minor, then 2 and 1, then none; all fixed. The heaviest: the last place's fee and refusal stayed on screen when the new place's quote failed.
- **The check:** `node scripts/verify.mjs --changed`: "the checks of the change passed", in 2 min 44 s.
- **The walk on the owner's phone** (Samsung A56, by night, 2026-12-30, after the merge; `local-run.mjs profile` with the made-up answers): the free delivery reached and not, one less and one more, a price that changed with «راجع» and «موافق», a choice that is gone, the restaurant closed. All stand as in the pictures. One fault: the restaurant's page opened a second cart over the first, so that each way round added a page, and the cart came back with its old answer; mended with two tests (`fix/cart-over-cart`). The pictures could not show it, since each starts from a cart opened once.
- **Not walked:** by day, no connection with the restaurant open, and removing with «تراجع» (the phone was in use by then): these stand on the tests and the pictures. They are walked in D.20c, with the mended way round, on the build that measures its movements.
- **What it took** (2026-12-29, 23:09 to 00:24 on 2026-12-30), beside the targets of the speed plan:

  | Measure                      | This slice | Target | D.19b to D.19d |
  | ---------------------------- | ---------- | ------ | -------------- |
  | From finished code to the PR | 35 min     | 45     | 80 to 115      |
  | Emulator, phone and builds   | 0 min      | 15     | about 36       |
  | Waiting loops                | 0 min      | 3      | about 18       |

  Reading and tests 23:09 to 23:29, the screen 23:29 to 23:49. The time to the pull request includes a wait for the owner's answer on the locked test, during which the critic worked. The zero is up to the pull request: the walk came after it, and took 6 min of build and about 5 of pressing, 11 beside the target of 15. Two runs of the check were stopped because a review's fix changed the code under them. Three compactions of the session while the slice was built.

## Before deploying

The server of D.20a first. New staging APKs of the customer app.

## To check on staging

On a phone, by day and by night: fill a cart under the minimum, past it and past free delivery; make an item unavailable, switch off a choice and change a price from the panel with the cart full; close the restaurant; remove and «تراجع»; airplane mode. Open the cart from a restaurant and from the home, and go back.

## Notes for the next session

- After D.20a.
- **Approved with this plan** (owner, 2026-12-29): Figma for the `expired` drawing alone; «تقريب» on the receipt when it is not 0; «تغيّرت خيارات {الصنف}» with «تعديل».
- Then D.20c, the cart's movements, which reads `.claude/state/cart/` too: nothing there is deleted before it.
- This slice is the first built with `pictures` and `window` in place of the emulator (workflow §5): note in the evidence the minutes spent on the emulator, the phone and builds, and from the finished code to the pull request.
- Checkout, still without a drawing, gets only what the shared quote and the texts change in it.
- Put off by the owner: suggested cheap items toward free delivery. Not wanted: removing by a swipe.
