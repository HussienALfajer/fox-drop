# D.22a What checkout needs from the server

Status: Done · Tier: T0 (two migrations, and an amount on the order) · Branch: `feat/checkout-server`
Spec: CU U51, U54, §7.3, §10.4, §10.5, §10.7; CA §9.5; AP §9.3.1; [architecture](../architecture/05-server.md) §5.2 · Definition of done: CU §19 items 5 and 13 (the server, the captain and the panel)

## Goal

An order can say how much the customer will have in hand, and the captain reads the change to bring. An address can be called «الأهل». Nothing in the customer app sends either yet: its screens are D.22b and D.22c.

## Plan

1. **Migration** `0155_customers_family_label.sql` and `0156_ordering_pay_with.sql` (`/db-migration`, one for each module; expand only):
   - `customers.addresses`: `addresses_label_values` takes `family` too. `addresses_custom_label` stays: only «آخر» has a name of its own.
   - `ordering.orders`: `orders_label_values` takes `family` too, and a new column `pay_with bigint`, null for "not said", with the check `orders_pay_with`: null, or above 0 with `pay_in` not null. It is in minor units of `pay_in`. The table is partitioned: the change goes on the parent, and the test looks at a partition.
   - The grants are the tables' own: check that they cover the new column.
2. **«الأهل»:** `family` in both `addressLabels`. The enum written by hand in `customer-orders.controller.ts` and the type in `order-views.ts` read that constant from now on. A redelivery copies the label as it is.
3. **«كم سيكون معك؟»** (`customer-orders.controller.ts`, `orders.service.ts`): the order command takes `payWith`, minor units of `payIn`, null when not said, which is also the default, so an app without it goes on working.
   - Its own schema, not `minor`, which allows a minus and any length: digits only, at most 12 of them. With `payIn` null it is refused (400).
   - It is an indication, as `payIn` is (U10), so it never refuses an order: when the currency is no longer accepted, or the amount is under what is due in it, or nothing is due (a code covered it all, also `"0"`), the order is placed and keeps null.
   - It is no part of the quote or of its version. It is part of the request that the idempotency key belongs to (`hashOf`), and left out of the hashed command when it is null: a command without it hashes as before the deploy, so an order retried across the deploy is still answered with itself.
   - A redelivery has null.
4. **Reading it** (`order-views.ts`, one function for the three readers): `payWith: { amount, currency, change } | null`. `change` is the amount less what is due in that currency by the order's own snapshot, "0" when it is exact. The whole is null when it no longer covers what is due, after an edit raised the total (AP §9.3.3); when nothing is due; and once the order has an outcome other than the normal one, whether its amount waits, was collected or is 0, because `total` no longer says what is due.
   - The customer's order, the captain's active order (`customer.payWith`) and the panel's order detail.
   - No other reader: not the offer, not the restaurant, not the reports.
5. **A personal code says so:** `personal` on `availableCodes` of the quote, for «كودك الشخصي». The list holds personal codes already and cannot tell them apart.
6. **Contract:** `pnpm generate:api`, in a commit of its own, with `personal` in the codes of the customer app's tests: the generated client refuses an answer without it.
7. **Captain app** (`work/order_view.dart`, unstyled like the rest of it): from acceptance until the order ends, in place of «الزبون سيدفع بـ {العملة}» when the amount is known: «مع الزبون {المبلغ}. جهّز الباقي: {الباقي}», or «مع الزبون المبلغ تماماً: {المبلغ}». It stands on the steps at the restaurant too, since the change is prepared before the door. The payment form does not change: the captain still records what they received.
8. **Panel:** the order detail says the amount and the change beside «سأدفع بـ», and a customer's address says «الأهل». The panel's own «المنزل» becomes «البيت», the name of CU §7.3.
9. **The tools:** `local-run.mjs cycle` places its order with `payIn` and `payWith`, and reads the change as the captain.
10. **Docs:** `docs/code` of `customers`, `ordering`, `captain` and `admin`; AP-33b and CU-13 in the checklist.

Size (workflow §3.1): 50 to 75 minutes, one compaction, measured against D.20a (97 minutes in the cloud in two sittings, with a panel form, a setting and a limit that this one does not have) and D.19a (25, with no migration). Apart from the screens because it is T0 and can be built in the cloud.

Files:

- Server: `migrations/0155_customers_family_label.sql`, `migrations/0156_ordering_pay_with.sql`, `customers/schema.ts`, `customers/address-fields.ts` (the description), `ordering/schema.ts`, `ordering/order-views.ts`, `ordering/orders.service.ts`, `ordering/redeliveries.ts`, `ordering/customer-orders.controller.ts`, `ordering/captain-orders.controller.ts`, `ordering/admin-orders.controller.ts`, `ordering/customer-quote.controller.ts`, `marketing/promo-codes.ts`, `marketing/promo-code-uses.service.ts`.
- Server tests: `database/migrations.test.ts`, `customers/customers.test.ts`, `ordering/place-order.test.ts`, `ordering/order-edits.test.ts`, `ordering/delivery.test.ts`, `ordering/order-edits-outcome.test.ts`, `ordering/redelivery-flow.test.ts`, `ordering/promo-code-order.test.ts`, `ordering/pay-with-ended.test.ts`, `marketing/promo-codes-available.test.ts`.
- Captain app: `lib/src/work/order_view.dart`, `lib/src/work/texts.dart`, `test/pay_with_test.dart`, `test/home_test.dart`, `test/fixtures.dart`; `app_ar.arb`.
- Customer app: `test/checkout_test.dart` (`personal` in its codes; nothing else changes there).
- Panel: `src/order-detail-page.tsx`, `src/customers.ts`, `src/locales/ar.json`, `src/customers.test.ts`, `e2e/orders.spec.ts`.
- Tools: `scripts/local-run.mjs`.
- Docs: those of point 10.

Tests written first:

- **The database:** `family` in both tables and in a partition of the orders; an unknown label refused; `family` with a name of its own refused; `pay_with` without `pay_in`, 0 and below refused; rows from before the migration stay as they are.
- **Saving «الأهل»:** saved, read, edited to «آخر» with a name and back; a name sent with it is dropped; an order from it keeps the label after the address is renamed.
- **Placing with an amount:** in the base currency and in another; exactly what is due; one unit under it keeps null and the order is placed; a currency no longer accepted; one with `payIn` null, a minus, letters and 13 digits are 400, never 500; a total of 0 with `"0"` is placed and keeps null; without the field; the same key again answers the same order, the same key with another amount is 422; the hash of a command without the field is the one of today.
- **The change:** exact, above, in a currency with its own rounding, by the order's own rates after the city's rates changed; an edit that lowers the total raises it, one that raises the total above the amount makes it null; one that lowers it to 0 makes it null; an outcome with its amount waiting, collected, and 0; a redelivery.
- **Who reads it:** the customer, the captain from acceptance and the panel; not the captain's offer, nor the restaurant.
- **The codes:** a compensation's code is personal, a visible one is not; the quote's version is the same with and without the field.
- **The captain app:** both sentences, on each step; without the amount, today's sentence; an order whose amount went null after an edit.
- **The panel:** the detail with an amount, exact, and without; the name «الأهل».

Checkpoints: the migrations; placing and reading; the codes; the contract; the captain and the panel; the tools and the docs.

## Stopped at

Done: every point of the plan is built, with the two fixes of the reviews.

## Evidence

2026-12-30, on the owner's machine.

- **Tests first:** the server's nine files 39 failed and 302 passed, the panel's unit tests 1 and 8, its `orders.spec.ts` 2 and 2, the captain's `pay_with_test.dart` 10 and 5, each for its reason; all passed after the code.
- **The check** (`node scripts/verify.mjs --changed`): the second run passed whole, server tests 2997 of 2997 in 257 files. The first ran before the reviews' fixes and failed in the server's step alone: 12 files lost their connection to the shared PostGIS ("Connection terminated unexpectedly") and `captain-offboarding.test.ts` passed its 5 s limit (in the backlog). Another project's database tests were running on the machine; what ended the connections was not found, since the container was gone.
- **Used for real:** `local-run.mjs cycle` passed whole: the captain read that the customer has 210 TRY and to bring 50; 18 ledger checks held. In the panel, order details with the amount and its change, and with the exact amount, and a customer's address «الأهل» (the last two set in the local database by hand).
- **Not looked at:** the captain app on a phone, since it has no sign-in screen yet; its widget tests hold both sentences on each step.
- **Two locked tests** of `migrations.test.ts` were wrong in their setup (they put the old check back over rows of `family`) and changed with the owner's yes. No expectation changed.
- Review: `reviewer` (high), two rounds. One finding to fix: a cancelled or rejected order went on showing the amount and its change; fixed with `pay-with-ended.test.ts`, which failed first. `security-reviewer` (high): nothing blocking, one low finding given to the owner. The critic: the captain's sentence stands under «تدفع للمطعم» on the way there; the panel's wording and an empty floor are in the backlog.
- Took: about 35 minutes, without 14 of waiting for the owner; 2 compactions.

## Before deploying

The migrations run with the deploy (expand only). A customer app built before this slice cannot read an address or an order whose label is `family`: no app is released, so give out new staging APKs with the server. The captain app never gets the label. A server from before this slice cannot answer such a row either, so going back means changing the label first, in `customers.addresses` and in `ordering.orders`, which keeps its own copy.

## To check on staging

Nothing for the owner to try before D.22c; `local-run.mjs cycle` shows it end to end.

## The plan's critique (2026-12-30)

A fresh `reviewer` (effort high) tried to refute this plan: nothing blocking, five important findings and three minor, all real and all taken.

1. The change was wrong after an outcome's amount was collected, or was 0: null for every outcome but the normal one (point 4).
2. A total of 0 refused the order: `"0"` is accepted and kept as null (point 3).
3. The new field changed the hash of requests without it: left out when null (point 3).
4. `personal` broke the customer app's tests, which no list named: added (point 6).
5. «طلباتي» cannot tell which order a lost command became, and an order missing from it proves nothing: only the answer to the retry settles it (D.22c point 6, CU U56). No server work.
6. The captain app never gets the label, and going back must also change the orders' copies ("Before deploying").
7. AP §9.3.1 had the pay-in currency twice: one line now.
8. The redelivery tests' file name.

Not checked: how long the constraint's scan holds its lock on staging's rows. The table is small there, and there is no production.

## Notes for the next session

- After the approval of this plan. D.22b needs its contract: it starts after this one is merged.
- **Decided while building:** the second captain of a handover reads the sentence too (from acceptance on); the panel says «معه المبلغ تماماً: {المبلغ}» when it is exact; a normally delivered order goes on showing the amount and its change, to the customer and in the panel.
- **Texts proposed here and not in the drawing:** the captain's two sentences, and «معه {المبلغ}، الباقي {الباقي}» in the panel.
- The customer's own order screen gets the amount in the contract, and shows it with its drawing (CU §11.1).
