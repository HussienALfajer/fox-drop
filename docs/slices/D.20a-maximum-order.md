# D.20a The maximum order, and what the cart needs from the quote

Status: Done · Tier: T0 (a migration, and a limit on money) · Branch: `claude/sweet-rubin-ak2ld0` (a cloud session)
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
7. **Customer app, today's screens only** (`checkout/problems.dart`): «الحد الأعلى للطلب {الحد}. احذف أصنافاً بقيمة {المبلغ}.» with «تعديل السلة», which goes back to the cart under checkout, or, after «أكمل بياناتك», to one with home under it. Today's cart shows the text without the action and turns «متابعة» off. A line with two problems of its choices has one tile. The designed cart is D.20b.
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

Done.

## Evidence

2026-12-29, in the cloud, two sittings of one session: 13:41 to 14:29 UTC (three compactions; stopped there by workflow §3.1) and 14:36 to 15:25 (no further compaction).

- **Tests first:** each layer's failed for its reason, then passed: the setting and the migration 514, `merchants` with the team's routes and fx, the quote, placing, order edits and geo 216; the panel 399 unit tests; `checkout_test.dart` 53.
- **The check** (`node scripts/verify.mjs --changed`): every step passed but two, each on one timing test under the machine's load, in packages this slice does not touch: `captain-offboarding.test.ts` (2953 of 2954 server tests passed) and `core_auth`'s `session_test.dart`; both were in the backlog. The two steps then ran whole, one after the other instead of together, on the same code: `verify.mjs server` passed (7 min) and `verify.mjs flutter` passed (8 min; customer 1189, captain 156, merchant 176). The browser tests ran inside the check for the first time in the cloud, with `TURBO_ENV_MODE=loose`.
- **Used for real** (`node scripts/local-run.mjs up`): `cycle` passed whole, with 18 ledger checks. In the panel a platform maximum of 50 under the restaurant's minimum warned; an own value of 90 and a word were refused, 7,500 held, the log showed it, and the way back returned to 50; 0 read «بلا حد أعلى» on both settings pages. A guest's quote with a maximum of 120: 120 of items passed, 240 answered `above_maximum_order` with an excess of 120.
- **The critic** (two rounds on the panel's pictures): six findings fixed, two in the backlog. **Not looked at:** the app's checkout and cart, since the cloud's machine has no emulator; the widget tests cover the text, its button and «متابعة». No movement of the app changed, so nothing was measured on a phone.
- **Reviews:** `reviewer` (high) and `security-reviewer`, two rounds, nothing blocking. Fixed, each with a test that failed first: «تعديل السلة» left the customer in a cart whose back closed the app; a platform maximum of 16 digits made every restaurant's status answer 500.
- Two locked tests were wrong and changed with the owner's yes: `admin-restaurant-status.test.ts` read columns that `audit.events` does not have, and `defaults.spec.ts` clicked a menu link that is folded away on that page. No expectation changed. Three older tests that compare a problem's whole shape got `optionIds`.

## Before deploying

The migration runs with the deploy (expand only, both columns null). A customer app built before this slice cannot read a quote that carries `above_maximum_order`: no app is released, so give out the staging APK with the server, before a maximum is set. The owner sets `order.max_items_value` before launch (AP §13 item 5).

## To check on staging

Set a maximum in the panel's settings, then a larger one for one restaurant; in the app, fill a cart above each.

## Notes for the next session

- **The text of the maximum** (point 7) is final (owner, 2026-12-29).
- **The plan's critique** (`reviewer`, high, 2026-12-29): one blocking finding, seven to fix and four minor, each checked in the code, all taken into the plan: the value that could not be removed (0 is none now); amounts in two currencies; an own value left behind that would have switched the limit off; «متابعة» in today's cart; the way back to the cart; both problems of a line's choices; the missing files and refusals; the fee outside the quote's version; the amounts in the change log; CU §10.6; the time; the defaults page.
- D.20b needs this contract: it starts after this one is merged.
- Not in the answer of the restaurant's page: nothing drawn there uses the maximum.
