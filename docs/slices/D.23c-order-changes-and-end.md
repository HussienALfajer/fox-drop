# D.23c What changes on the way, help, and how the order ends

Status: Planned · Tier: T1 · Branch: `feat/order-end`
Spec: CU U61 to U63, §11.4 to §11.10, §12.1, §12.3, Appendix C; [design method](../process/design-method.md) §4, §5 · Definition of done: CU §19 items 18 to 21 (the screen)

## Goal

Whatever happens to the order is told once, in one card, with what to do about it. The customer cancels while they can, finds help at every moment, hears the captain at the door, and sees how the order ended with the next step ready.

## Plan

The approved drawing is `.claude/state/order/` (owner, 2026-12-30), on the owner's machine only, so this slice is built **locally**. Its 35 states: `item`, `edited`, `time`, `swap`, `handover`, `late`, `lateCode`, `stop`, `two`, `three`, `pushOff`; `ring`, `someoneRing`; `help`, `helpLate`, `helpRoad`, `helpWhere`; `cancel`, `cancelNone`, `cancelOther`, `cancelLost`, `race`; `delivered`, `trailEnd`, `doneEnd`, `free`, `less`, `againDone`; `noItems`, `noShut`, `noAnswer`, `byOps`, `byMe`, `failed`, `failedDues`.

**The server's part** comes first, with its contract in a commit of its own (no migration): `captain.changed: 'before_pickup' | 'handed_over' | null` on the customer's order.

- `before_pickup`: while `accepted` or `ready`, the order has a row of `reassignments` and a captain now.
- `handed_over`: while `picked_up` or `arrived`, a handover to this captain has `received_at`. An open one, or one that was closed without the receipt, says nothing.
- A reassignment before the pickup is not told after it. Null in the list of active orders.

1. **One card for what changed** (`orders/order_notices.dart`, new, pure, and `cart/fox_card.dart`): in the order of `NOTES` in `src/data.js`: the emergency stop, the item, the race, the edit, the time, the captain, the late apology, the notifications.
   - Several stand in one card, each with its own action; the worst gives the card its colour and the fox his face.
   - What was feared and has happened is not said twice: no emergency delay beside «متأخر», and no apology beside its code.
   - The time and the captain are told while the server tells them (`promiseMoved` of D.23b, `captain.changed`). The race stays until the order is picked up, or until the page is left.
2. **The codes** (`checkout/coupon.dart`'s shape): the late code and the compensation, with «نسخ» and its end date; a tap on it opens «أكوادي».
3. **Help** (`orders/order_help_sheet.dart`): the two ways to support (a missing number hides its row), the FAQ, «تريد تغيير العنوان؟» that opens in its place with §11.10's text for before and after the pickup, and cancelling: the button while `placed`, the explanation with its warning until the pickup, «لا يمكن إلغاء الطلب الآن» after it. «مساعدة» stays after the order ended, without the last part.
4. **Cancelling** (`orders/cancel_order_sheet.dart`): the reasons as `FoxOption`, the text for «سبب آخر», «اختر السبب أولاً» under them, «تعذّر الإلغاء، حاول مرة أخرى» without losing the choice, «نعم، ألغِ الطلب» in the new red kind of `FoxButton` on its pale ground, and «إبقاء الطلب». «إلغاء الطلب» on the screen has the red edge alone.
   - The race: the sheet closes, and the card says it with «تواصل مع الدعم», in place of the snackbar that leaves.
   - The logic of `cancel_order.dart` does not change.
5. **The ring** (`orders/door_ring.dart`): the whole screen, with the fox at the door, what to prepare, how much of the 30 seconds is left, and the two buttons. When it rings, for how long, and what answers it do not change.
6. **Delivered:** the hour, the receipt with what the captain received and gave back, or «لم تدفع شيئاً لهذا الطلب», or the amount before the reduction; «اطلب مرة أخرى», «الإبلاغ عن مشكلة» or the state of the report, as today.
   - **The rating** (U62): five stars on the screen; the sheet no longer opens by itself. A star opens today's sheet with that many chosen for the restaurant. What was sent stands in their place.
   - The sheet of the rating and the report's page keep today's look: CU §12 has no drawing yet.
7. **Not completed** (§11.9): the fox of its case, the title, the reason, and «لن تدفع شيئاً لهذا الطلب» wherever that is so; then what is next: «اطلب بدون الأصناف غير المتوفرة», the similar restaurants in the home's cards, «اطلب مرة أخرى» as the main button, or «تواصل مع الدعم». The receipt says «قيمة الطلب», without a total to pay.
   - Dues after a failed order: today's texts and the office's sheet of checkout, only once the server says the account owes.
   - An end that arrives while the customer looks at the map, a sheet or the ring closes them and is told.
8. **Three drawings** become vectors, in `docs/brand/character/scenes/`: `declined`, `undelivered`, `cancelled` (Figma's Vectorize, in the browser: the owner allowed it on 2026-12-30 for these drawings only).
9. **What goes:** `late_apology_banner.dart`, `order_again_section.dart`, the rest of the unstyled `order_screen.dart` and of `notifications_off_banner.dart` that nothing reads any more.
10. **Pictures:** in `order_layout_test.dart` of D.23b; `local-run.mjs pictures order`.
11. **Docs:** the brand's README, `docs/code`, CU-18 to CU-21 in the checklist; the reds of `FoxButton` in the workshop.

The phone: one short walk (cancel, the ring, delivered, rejected), and no measuring.

Size (workflow §3.1): 100 to 130 minutes and three compactions, measured against D.22b (85 minutes, four) and D.20b (75, three). Apart from D.23b for reason 4. At a third compaction with building still left it stops at its green checkpoint, and point 7's dues are what can wait.

Files:

- `apps/server/src/modules/ordering`: `order-views.ts`, `customer-orders.controller.ts`, `handover.ts` or `order-assignments.ts` (whichever reads handovers today); tests `reassignment.test.ts`, `handover-flow.test.ts`.
- `apps/customer/lib/src`: `orders/order_notices.dart`, `orders/order_end.dart`, `orders/rating_part.dart` (three new), `orders/order_screen.dart`, `orders/order_help_sheet.dart`, `orders/cancel_order_sheet.dart`, `orders/door_ring.dart`, `orders/order_again.dart`, `orders/order_tells.dart`, `orders/order_receipt.dart`, `orders/rate_order_sheet.dart`, `orders/report_section.dart`, `cart/fox_card.dart`, `checkout/coupon.dart`, `emergency_stop.dart`, `notifications/notifications_off_banner.dart`, `account/office_sheet.dart`, `fox/fox_scene.dart`; `orders/late_apology_banner.dart` and `orders/order_again_section.dart` (removed).
- `packages/core_ui`: `lib/src/button.dart`, its test, `widgetbook/lib/buttons.dart`.
- Strings and checks: `app_ar.arb`; `scripts/raw-values.mjs` (`orders/` whole but the sheets of CU §12); `scripts/smoothness/answers.mjs`.
- `apps/customer/test`: `order_notices_test.dart`, `order_end_test.dart` (two new), `order_layout_test.dart`, `orders_test.dart`, `ratings_test.dart`, `reports_test.dart`, `notifications_test.dart`.
- Docs: those of point 11, and the three drawings.

Tests written first:

- **The server, the captain:** the first one; withdrawn with none yet (no captain at all); the second one before the pickup; the same after the pickup says nothing; a handover offered, declined, assigned, received; two handovers.
- **The card:** each notice alone; every pair of neighbours; all at once; the two that are not said twice; each leaves when the server stops telling it; none after the end.
- **Cancelling:** no reason, each reason, the text of «سبب آخر», the reasons that changed in the panel, no answer and the retry with the same key, the race, an end meanwhile, a re-delivery.
- **Help** in each status, with one number, with none; the address before and after the pickup.
- **The ring:** everything `orders_test.dart` holds today; for someone else; what is due with an outcome of less or of nothing; the bar at 0, 15 and 30 s; opened in its middle.
- **Every row of §11.9:** its fox, its words, its buttons; «لن تدفع شيئاً» only where it is so; the similar restaurants none, one, five, not read.
- **Delivered:** each way of paying, several currencies, exactly; free; less; a re-delivery without stars and with a report; the rating sent in part, sent whole, past its three days.
- **The stars:** nothing opens by itself; a star opens the sheet with its number; the sheet left keeps nothing.
- **Layout and a screen reader:** as D.23b.

Checkpoints: the server and its contract; the card and the codes; help and cancelling; the ring; delivered; not completed; what goes; pictures; the phone; docs and evidence.

## Stopped at

Not started.

## Evidence

## Before deploying

The server first: one new field. Then new staging APKs of the customer app.

## To check on staging

On a phone: cancel an order; let the restaurant accept while the sheet of cancelling is open; ring from the captain and answer «أنا قادم»; an order delivered and rated with one star touched; an order refused for a missing item, then «اطلب بدون الأصناف غير المتوفرة».

## Notes for the next session

- After D.23b.
