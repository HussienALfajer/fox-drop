# D.23b The order while it runs

Status: Planned · Tier: T1 (tricky logic: effort high) · Branch: `feat/order-screen`
Spec: CU U58, U61, §11.1 to §11.3, §11.7, §8.4; [design method](../process/design-method.md) §4, §5 · Definition of done: CU §19 items 16 and 17 (the screen)

## Goal

From the sending to the door the largest thing on the screen is the answer of the moment: when it comes, then how much to prepare. Under it stand the captain, the money, the address and the receipt. The screen is whole and still: its movements are [D.23d](D.23d-order-movements.md).

## Plan

The approved drawing is `.claude/state/order/` (owner, 2026-12-30), on the owner's machine only, so this slice is built **locally**. Its 37 states: `placed`, `accepted`, `assigned`, `there`, `ready`, `readyThere`, `readyAlone`, `picked`, `half`, `near`, `mapRoll`, `noPoint`, `noPointCar`, `arrived`, `coming`, `someone`, `someoneTold`, `dueRoad`, `dueLess`, `dueNone`, `noChoice`, `dollars`, `lines`, `editedOpen`, `trail`, `sentEnd`, `doorEnd`, `again`, `againDoor`, `wait`, `noNet`, `stale`, `staleKitchen`, `stalePlaced`, `longPlaced`, `long`, `longDoor`.

**The server's part** comes first, with its contract in a commit of its own (no migration):

- **The time before** (`order-views.ts` or a small reader beside `time-changes.ts`): `promiseMoved: { from, at } | null` on the customer's order. The newest of the order's `time_changes` and of its `order_edits` with a `promised_before`; `from` is that row's `promised_before`. Only while `accepted`, `ready` or `picked_up`, the statuses in which operations can move it (`TIME_CHANGEABLE`); null otherwise and in the list of active orders.
- **What is due, in every currency:** `outcome.equivalents`, from `amountEquivalents` of the view, as the captain's order has it. Empty when the amount is 0.
- **The restaurant's picture:** `logoKey` and `categories` on the order's `restaurant`, as a restaurant's card has them (`card` in `customer-browsing.controller.ts`), through the public service of `merchants`; the app finds the category's drawing as the home does. The logo may be null and the categories empty.
- The new fields go into the fixtures of the customer app's tests: the generated client refuses an answer without a required field. `local-run.mjs cycle` moves the time once and reads the one before as the customer.

1. **What the order says** (`orders/order_tells.dart`, new, pure): from the order, the clock, the feed and what the map knows, one answer: the scene (sent, street, map), the fox's stage, the small line, the large one and the one under it, the title, its line, the step, and which parts stand below. `titleOf` and `stepOf` of `order_live.dart` stay the one source that the home reads too.
   - **What is due** is `amountDue` everywhere, also in the large amount at the door, which today can say the old total. It is first in the currency the customer chose, then in the others.
   - **The minutes** are the promised time less the server's clock. Under one minute they are not shown, and the time stands alone until the order is «متأخر», 20 minutes past it (`lateApologyAt`); no minute is ever below 1.
   - **«متأخر»** stands with «كان موعده {الساعة}», the promised time, and gives no new one.
   - A time that moved stands beside the one before, struck through (`promiseMoved`).
   - On the way with a live position and a line: «الكابتن {الاسم} على بُعد …», and under 150 m «اقترب منك» with what to prepare; else «الكابتن {الاسم} استلم طلبك».
2. **The head** (`orders/order_head.dart`, new, with `order_sent.dart` as it is approved): one place of three scenes. The sent scene stays, with «مساعدة» beside the way back, smaller only on a small phone at 130%. The street: the stage of `OrderFox` in its sun, the town paler behind the words. From the pickup `CaptainMap`, with the time on a tile of its own; until the first position has come and the map is drawn, the street stays.
   - A captain on foot, without a position: the fox who walks. With a car or a bicycle: the fox with the bag. Never the scooter.
   - Scrolled away, the bar says the title and the time.
3. **The five steps** with the spec's names under them; «المسار» opens the times (`orders/trail_sheet.dart`, new) from the order's `timeline`, the next step told apart, the delivery «حوالي {الساعة}».
4. **The captain's card** (`orders/captain_card.dart`, new): the fox's head in the photo's place, the name, the vehicle, «اتصال» from the pickup; after the ring's answer «أخبرنا الكابتن أنك قادم», or «… ستتصل بـ{المستلم}», from `doorPing.answer`.
5. **The money** (`orders/money_part.dart`, new), from the pickup: what is due in every currency, «قلت إنه سيكون معك» and «الباقي مع الكابتن», or the currency alone. At the door the amount has gone up into the head. «لن تدفع شيئاً» when nothing is due.
6. **The address** as checkout shows it, with who receives it.
7. **The receipt** (`orders/order_receipt.dart`, new, on the paper, the rows and the tear of `cart_receipt.dart`): closed at first; the items with their options and notes, «أُضيف», «حُذف» and «كانت {ن}، وصارت {ن}»; the money lines of §12.3; the total, and «المطلوب الآن» where it is another amount.
8. **A free re-delivery** says so under its title, with a total of 0, and has no cancelling.
9. **Without a connection:** the calm strip «لا يوجد اتصال. آخر تحديث {الساعة}» with «إعادة المحاولة», over the order as it was. `LiveFeed` says when it last read (`packages/core_realtime`). Shown after 10 s without the feed and without a successful read, so a short drop says nothing.
   - Opening: the town with the mark that fills, and the shapes of what comes. Not opened: the offline fox with «إعادة المحاولة»; an order that is not this account's keeps today's answer.
10. **What stays as it is until D.23c:** today's banners of §11.6 and the codes, in their place under the steps; the sheets of help and cancelling; the ring; and the whole screen of an order that ended.
11. **One drawing** becomes a vector: `walking` (Figma's Vectorize, in the browser: the owner allowed it on 2026-12-30 for these drawings only), in `docs/brand/character/order-stages/`.
12. **Pictures:** each state is a test of `order_layout_test.dart` that ends with `picture`; `local-run.mjs pictures order`.
13. **Docs:** the brand's README, `docs/code`, CU-16, CU-17 and CU-19 (the time) in the checklist.

The phone: one short walk of a whole order, and no measuring, since D.23d measures it.

Size (workflow §3.1): 120 to 150 minutes and three compactions, 20 to 30 of them for the server, measured against D.22c (95 minutes, six, 55 states) and D.20b (75, three, 44 states). The whole screen has 78 states, so it is split where the order stops running (reason 4). At a third compaction with building still left it stops at its green checkpoint, and point 9 is what can wait. The server was a slice of its own in the first plan; the owner asked for fewer slices (2026-12-30), and everything waited for it.

Files:

- `apps/server/src/modules`: `ordering/time-changes.ts`, `ordering/order-views.ts`, `ordering/customer-orders.controller.ts`, `merchants/merchants.service.ts`; tests `ordering/order-time-and-item-report.test.ts`, `ordering/order-edits.test.ts`, `ordering/order-edits-outcome.test.ts`, `ordering/customer-timeline.test.ts` (or a new `customer-order-changes.test.ts`, when a file would grow past its subject). `scripts/local-run.mjs`.
- `apps/customer/lib/src`: `orders/order_tells.dart`, `orders/order_head.dart`, `orders/trail_sheet.dart`, `orders/captain_card.dart`, `orders/money_part.dart`, `orders/order_receipt.dart` (six new), `orders/order_screen.dart`, `orders/order_sent.dart`, `orders/order_live.dart`, `orders/captain_map.dart` (its call only), `cart/cart_receipt.dart`, `home/order_card.dart`, `fox/order_fox.dart`, `fox/fox_scene.dart`.
- `packages/core_realtime`: `lib/src/live_feed.dart`, `test/live_feed_test.dart`.
- Strings and checks: `app_ar.arb`; `scripts/raw-values.mjs` (each new file of `orders/`); `scripts/smoothness/answers.mjs`.
- `apps/customer/test`: `order_tells_test.dart`, `order_screen_test.dart`, `order_layout_test.dart` (three new), `orders_test.dart`, `order_sent_test.dart`, `order_card_test.dart`, `fixtures.dart`.
- Docs: those of point 13, and the drawing.

Tests written first:

- **The server, the time:** never moved; moved once, twice (the one before the last); moved by an edit back to preparing; an edit without a time says nothing; the newest of both kinds; in each status, and null once `arrived`, delivered or cancelled.
- **The server, what is due:** a reduced amount in the other currencies by the order's own snapshot, with each one's rounding, after the city's rates changed; 0; collected.
- **The server, the restaurant:** with a logo and a category, without either; the same values as its card. The list of active orders and the captain's, restaurant's and panel's answers are unchanged.
- **Every row of §11.2:** its scene, its words, its step, its parts; a pickup request still open stays at the restaurant's step.
- **The time:** 34, 2, 1 and 0 minutes; between the promised time and «متأخر»; late; moved; moved and late; a phone whose clock is an hour off; past midnight.
- **What is due:** the total; an outcome of less, and of nothing, on the way and at the door; a free re-delivery; the chosen currency first, one no longer in the answer; the home's card says the same amount.
- **What they will have:** with change, exact, the currency alone, nothing said; gone when an edit raised the total.
- **The captain:** none, assigned, there, taken away again, another; «اتصال» only with `canCall`; each vehicle; without a position.
- **The door:** both answers of the ring, from this phone and from another; an order for someone else.
- **The receipt:** each mark of an edit; the money lines; long names; a removed item with options.
- **Without a connection:** 9 and 10 s; the time of the last read; back; opened without one; an order of another account.
- **It changes under the customer's hand:** the receipt open, the sheet of the times open, scrolled down: each stays as it is.
- **Layout and a screen reader:** 360×640 to 412×915, 100 and 130%, day and night; what is read, and in which order; a change of state is said once.

Checkpoints: the server and its contract; what it says; the head; the steps and the times; the captain, the money, the address; the receipt; the connection; pictures; the phone; docs and evidence.

## Stopped at

Not started.

## Evidence

## Before deploying

The server first: new fields only, so an app from before it goes on reading the order. Then new staging APKs of the customer app.

## To check on staging

On a phone: one order from the sending to the door, the restaurant and the captain moved from the panel; the time moved once; the amount lowered; the connection cut on the way.

## Notes for the next session

- After D.23a, whose map the head holds.
- The large amount at the door is wrong today when operations set another one (`study.md`, 1). It is mended here, not earlier, unless a real order comes first.
