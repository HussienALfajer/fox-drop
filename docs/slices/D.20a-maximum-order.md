# D.20a The maximum order, and what the cart needs from the quote

Status: In progress · Tier: T0 (a migration, and a limit on money) · Branch: `claude/sweet-rubin-ak2ld0` (a cloud session)
Spec: AP D29, §9.6.4, §9.6.5, §9.12.4, Appendix A; CU U21, Q27, §10.2, §10.6, Appendix C · Definition of done: CU §19 item 12 (an order above the maximum cannot be sent)

## Goal

The owner sets the largest order the platform takes, and another for one restaurant; an order above it is refused, and the app says by how much. The quote also tells the cart what its approved drawing shows and today's answer leaves out.

## Plan

1. **Migration** `0154_merchants_maximum_order.sql` (`/db-migration`; expand only): `merchants.restaurants.maximum_order bigint` and `maximum_order_currency text`, both null (the platform's value holds). Checks: both or neither; above 0. The application role's grants are the table's: check that they cover the new columns.
2. **The platform's value:** `order.max_items_value` in `settings/catalogue.ts`: the catalogue's `money`, where 0 is no maximum, per city, `beforeLaunch`, OWN, a reason required. It moves from "Decided, not built yet" into the table of AP Appendix A, which `catalogue.test.ts` compares. Unset or 0, there is no maximum. The 0 is needed: a setting entered before launch cannot be reset, and any amount in the old currency blocks a change of the base currency (`fx.service.ts`), so without it the value could never be removed and the base never changed. The panel's settings page shows it by itself; «الإعدادات الافتراضية» (AP §9.12.4) has a fixed list, `DEFAULT_KEYS`, where it goes after `merchant.default_min_order`, with its label. Both pages say that 0 is no maximum; the texts go into `ar.json`.
3. **A restaurant's own value** (`restaurant-status.service.ts`, beside the maximum active orders): `PUT /v1/admin/restaurants/{restaurantId}/maximum-order` with `{ maximumOrder: money | null }`, `restaurants.manage` (OWN, OPS), audited as `restaurant.maximum_order`; null returns to the platform's.
   - Refused, each with its status in `answer()`, which rethrows a refusal it does not know: 0 or less (`invalid_maximum_order`, 400), a currency that `checkBaseCurrency` refuses (`not_in_base_currency`, 400), a value under the restaurant's minimum order (`maximum_below_minimum`, 400). `saveOperations` refuses a minimum above the restaurant's own maximum with the same code, and the panel says why.
   - The two are compared only in one currency: until the first order `checkBaseCurrency` takes any currency of the city, so that the base can change.
   - The own value's currency joins `useCityAmounts`, so a base change is refused as for a minimum order.
   - The admin's status answer (not the restaurant's own) gets `maximumOrder: { own, platform }`.
4. **The quote** (`quote.ts`, `quote.service.ts`, `customer-quote.controller.ts`):
   - `maximumOrder: { amount, currency, exceeded, excess } | null`: the own value, else the platform's, compared with the items value before discounts (Q27). Equal to it passes. An own value left in another currency than the base cannot be compared: the platform's holds then, never no maximum, and the panel's status page says so.
   - The problem `above_maximum_order`. Placing refuses on any problem of its own quote, so nothing else is needed there (one lowered between that quote and the commit, milliseconds later, passes, as for the minimum), and an accepted order is never checked again (order edits, AP §9.3.3).
   - `money.fullDeliveryFee` in the answer: the fee before the free-delivery threshold, by the same rule and distance (`deliveryFeeFor`), for the struck-through amount beside «مجاني». It is information: on `Quote` it stands beside `deliveryFree`, outside `QuoteMoney`, which is hashed whole into the quote's version, and the controller puts it into `money`.
   - `problems[].optionIds`: on `option_not_found` and `option_unavailable`, the choices that are gone; empty elsewhere. `priceLine` returns at the first choice it does not find: it now goes on, so one gone and one off are both reported. An order edit still refuses such a line.
5. **Contract:** `pnpm generate:api`, in a commit of its own. With it, the old thanks for a vote in the description of `alreadyVoted` (backlog, D.18c).
6. **Panel** (`restaurant-status-page.tsx`): the maximum that applies and where it comes from, a form for the restaurant's own value and «العودة إلى حد المنصة»; one line when the maximum that applies is under the restaurant's minimum, since nobody can order there then. The change log names the action and shows both amounts (`changeValue` knows no money yet).
7. **Customer app, today's screens only** (`checkout/problems.dart`): «الحد الأعلى للطلب {الحد}. احذف أصنافاً بقيمة {المبلغ}.» with «تعديل السلة», which goes to `/cart` by its path: after «أكمل بياناتك» the cart is no longer under checkout. Today's cart shows the text without the action and turns «متابعة» off. A line with two problems of its choices has one tile. The designed cart is D.20b.
8. **Docs, in the same pull request:** AP Appendix A; CU §10.2 (the maximum is built), §10.6 (the quote holds the full delivery fee and the choices that are gone) and Appendix C (the text is no longer proposed); CU-12 in the checklist; the backlog's line on the maximum order; `docs/code` of `merchants`, `ordering` and `admin`.

Size (workflow §3.1): 80 to 110 minutes, one compaction, with a full check after each layer (T0); D.19a took 25 minutes with no migration, no panel and one check, so this is an estimate more than a measure. Apart from the screen because it is T0 and can be built in the cloud.

Files:

- Server: `migrations/0154_merchants_maximum_order.sql`, `merchants/schema.ts`, `merchants/merchants.service.ts`, `merchants/restaurant-status.service.ts`, `merchants/restaurant-drafts.service.ts`, `merchants/admin-restaurant-status.controller.ts`, `merchants/admin-restaurant-drafts.controller.ts`, `settings/catalogue.ts`, `geo/delivery-fee.ts`, `geo/geo.service.ts`, `ordering/quote.ts`, `ordering/quote.service.ts`, `ordering/customer-quote.controller.ts`, `customers/customer-profile.controller.ts` (the comment).
- Server tests: `database/migrations.test.ts`, `merchants/admin-restaurant-status.test.ts`, `merchants/restaurant-drafts.test.ts`, `settings/catalogue.test.ts`, `geo/geo.test.ts`, `ordering/quote.test.ts`, `ordering/quote-route.test.ts`, `ordering/place-order.test.ts`, `ordering/order-edits.test.ts`, `identity/admin-team.test.ts` (its list of routes).
- Panel: `restaurant-status.ts`, `restaurant-status-page.tsx`, `restaurant-profile.ts`, `restaurant-drafts-page.tsx`, `city-settings.ts`, `city-settings-page.tsx`, `locales/ar.json`, `city-settings.test.ts`, `restaurant-status.test.ts`, `restaurant-profile.test.ts`, `e2e/restaurants.spec.ts`, `e2e/defaults.spec.ts`.
- Customer app: `checkout/problems.dart`, `checkout/quote_widgets.dart`, `cart/cart_screen.dart`, `test/checkout_test.dart`, `test/fixtures.dart`; `app_ar.arb`.

Tests written first:

- **The limit** (`quote.test.ts`, with fast-check): one unit under, at and one over; no maximum; the excess is exactly what must go; never negative; the items value before a discount.
- **Which one holds** (`quote-route.test.ts`): the platform's; the restaurant's own above and below it; back to the platform's; unset; 0; an own value in another currency leaves the platform's.
- **Placing** (`place-order.test.ts`): refused above; a maximum lowered between the quote and «تأكيد الطلب» refuses with the new quote; an order already placed stands, and an edit above the maximum goes through.
- **Setting it** (`admin-restaurant-status.test.ts`): OWN and OPS only; each refusal; a suspended and a terminated restaurant; the audit entry; a repeat records nothing. In `restaurant-drafts.test.ts`, a minimum raised above the own maximum; both ways with two currencies, where nothing is compared.
- **The panel's two settings pages:** the value set, and 0 saved and shown as no maximum.
- **The base currency:** a change is refused while an own maximum or the platform's is in another; the platform's set to 0, the base changed, and set again.
- **The fee** (`geo.test.ts`): `fullDeliveryFee` with a flat fee, a distance band and a minimum fee, under and at the threshold; the quote's version is the same with and without it.
- **The choices** (`quote.test.ts`): one gone, two gone, one gone and one off; none on a gone item.
- **The app:** the text and its action; the cart opens also after «أكمل بياناتك» from checkout; today's cart keeps «متابعة» off above the maximum.

Checkpoints: the migration and the setting; the restaurant's own value; the quote; the contract; the panel; the app's text and the docs.

## Stopped at

Built: the server, the contract and the panel, with their notes in `docs/code`. The session stopped here at its third compaction (workflow §3.1). Next: «The rest», in a new session on this branch, in the same pull request.

## The rest

T0 (the pull request holds the migration), one session, 40 to 60 minutes. No pull request is open yet.

1. **The app's tests** are written and seen failing, and wait in `docs/slices/D.20a-app-tests.patch` because nothing known to fail is pushed: `git apply` it, delete it, and list `apps/customer/test/checkout_test.dart` in `.claude/state/locked-tests.txt` with the slice's other test files ("Files" above).
2. **The customer app** (point 7 of the plan):
   - `checkout/problems.dart`: a case for `above_maximum_order` with a new `ProblemAction` for «تعديل السلة»; one tile for a line with several problems of its choices.
   - `checkout/quote_widgets.dart`: `ProblemTile` takes the way to the cart as it takes «تغيير العنوان»; without one the text stands alone.
   - `checkout/checkout_screen.dart`: `context.go('/cart')`. `cart/cart_screen.dart`: «متابعة» off above the maximum too.
   - `app_ar.arb`, then `flutter gen-l10n` in `packages/core_l10n`; `test/fixtures.dart`; the quotes in `scripts/smoothness/answers.mjs` and in the app's other tests get the new fields (`maximumOrder`, `money.fullDeliveryFee`, `problems[].optionIds`).
3. **Docs:** CU Appendix C (the text is no longer "proposed"), CU-12 in `docs/launch/dod-checklist.md`, `docs/code/apps/customer.md`, the roadmap's line.
4. **Before the pull request:** pictures of the panel's «الحالة والحساب», «الإعدادات الافتراضية» and «الإعدادات» and of the app's checkout and cart, with the `critic`; the check; `reviewer` (high) and `security-reviewer`; the evidence below completed.

## Evidence

First session (2026-12-29, 13:41 to about 14:30 UTC, in the cloud, three compactions):

- Server: the setting and the migration 514 tests, `merchants` with the team's routes and fx 272 (two more failed on a wrong locked test and passed after its correction), the quote, placing, order edits and geo 216; types clean.
- Panel: 399 unit tests, types and lint clean; 140 of 141 browser tests in one run in Chromium's headless shell, the last after its correction, run directly because `verify` cannot start them in the cloud (backlog).
- The check (`node scripts/verify.mjs --changed`) ran on the server's and the contract's tree and failed. Server: 2949 passed, 4 failed in `emergency-stop`, `order-edits-outcome` and `promo-code-order`, which compare a problem's whole shape: `optionIds` added there, 29 of 29 pass. The browser step cannot start in the cloud (backlog), and `core_auth`'s `session_test.dart` failed under load (backlog; 16 of 16 alone). What these two stopped was run directly: the portal 60 unit and 6 browser tests, `core_platform` 18, captain 156, merchant 176, customer 1184 with only the three waiting tests failing.
- **The check has not passed as a whole yet**, and has not run on the panel's tree: "The rest" runs it on the finished one.
- Two locked tests were wrong and changed with the owner's yes: `admin-restaurant-status.test.ts` read columns that `audit.events` does not have, and `defaults.spec.ts` clicked a menu link that is folded away on that page. No expectation changed.

## Before deploying

The migration runs with the deploy (expand only, both columns null). A customer app built before this slice cannot read a quote that carries `above_maximum_order`: no app is released, so give out the staging APK with the server, before a maximum is set. The owner sets `order.max_items_value` before launch (AP §13 item 5).

## To check on staging

Set a maximum in the panel's settings, then a larger one for one restaurant; in the app, fill a cart above each.

## Notes for the next session

- **The text of the maximum** (point 7) is final (owner, 2026-12-29).
- **The plan's critique** (`reviewer`, high, 2026-12-29): one blocking finding, seven to fix and four minor, each checked in the code, all taken into the plan: the value that could not be removed (0 is none now); amounts in two currencies; an own value left behind that would have switched the limit off; «متابعة» in today's cart; the way back to the cart by its path; both problems of a line's choices; the missing files and refusals; the fee outside the quote's version; the amounts in the change log; CU §10.6; the time; the defaults page.
- D.20b needs this contract: it starts after this one is merged.
- Not in the answer of the restaurant's page: nothing drawn there uses the maximum.
