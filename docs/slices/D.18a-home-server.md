# D.18a What the home screen needs from the server

Status: In progress · Tier: T0 (a migration) · Branch: `feat/home-screen-server`
Spec: CU §8.1, §12.3; AP §9.13 «التصنيفات»; [brand](../brand/README.md#the-food-categories) «The food categories» · Definition of done: the server's part of CU §19 items 7 and 25

## Goal

The app can tell which drawing a category has, and can offer past orders for ordering again from the list it already reads. The owner chooses each category's drawing in the panel.

## Plan

**14 files, but server, contract and panel together, which workflow §3.1 splits:** kept as one slice by the owner's choice (2026-12-27), who also chose the panel's select over matching a category by its name.

1. **Category drawing.** `content.categories` gets `drawing`, nullable text with a `CHECK` on its shape (`^[a-z0-9-]{1,40}$`), not on the list: a new drawing must not need a migration. The list lives in `categories.service.ts`: `shawarma`, `burger`, `kebab`, `pizza`, `falafel`, `knafeh`, `chicken`, `juice`.
   - The migration fills it for the active categories whose name is exactly «شاورما», «برغر», «مشاوي», «بيتزا», «فلافل», «حلويات», «دجاج» or «عصائر». Any other stays null. Expand only: the server version still running ignores the column.
   - The panel's update takes `drawing` (a code of the list, or null). It is **optional**: a body without it leaves the drawing as it is, so a panel page opened before the deploy cannot clear it. An unknown code is `invalid_value`. The edit is audited with before and after, like the name.
   - `GET /v1/customer/categories` and the panel's list answer `drawing` as a **string, not an enum**: a generated Dart enum refuses a value it does not know, and an old app must go on working when a drawing is added.
2. **Order history.** Each order of `GET /v1/customer/orders` gets:
   - `lines`: name and quantity, in the order's own order, without the lines an edit removed;
   - `orderAgain`: the rule of `GET /orders/{id}` (delivered, rejected or cancelled; never a re-delivery; only while the customer sees the restaurant), from **one** shared function, so the two answers cannot differ.
   - Both are read once for the page (`restaurantsById`, one read of the lines), never once per order. The lines are read by order id **and** `placed_at`, the partition key.
3. **Contract:** `pnpm generate:api`, in a commit of its own.
4. **Panel, «التصنيفات»:** a select «الرسم في التطبيق» in each category's form, with the eight names in Arabic and «بلا رسم: تظهر الصورة المرفوعة». Unstyled, as the page is. A saved code the page does not know stays as an option of its own; `drawing` is sent only when it was changed; the text of `invalid_value` covers it.
5. **Docs:** AP §9.13 (the drawing) and `docs/code` for `content`, `ordering` and the panel.

Files (hand-written, 14):

- `modules/content` (4): `schema.ts`, `categories.service.ts`, `admin-content.controller.ts`, `app-content.controller.ts`.
- `apps/server/migrations` (1): `0153_content_category_drawing.sql`, generated, then the fill added by hand.
- `modules/ordering` (2): `orders.service.ts`, `customer-orders.controller.ts`.
- Server tests (2): `content/categories.test.ts`, `ordering/order-history.test.ts`.
- `apps/customer/test` (1): `my_orders_test.dart`, whose answer needs the new fields: the generated client refuses an order without them. It goes with the contract's commit.
- `apps/admin` (4): `src/categories.ts`, `src/categories-page.tsx`, `src/locales/ar.json`, `e2e/categories.spec.ts` (new).

Tests written first:

- `categories.test.ts`, the fill, by running the migration's own statement again on prepared rows as «migration 0107» does there: the eight names get their drawing, another name and a removed category stay null; a badly shaped value is refused by the database.
- `categories.test.ts`, the service: set, change and clear the drawing; a body without it keeps it; an unknown code is refused and nothing changes; the audit has before and after; the customer's list answers it, null included; a role without `content.categories` is refused.
- `order-history.test.ts`: lines and quantities, without a removed line; `orderAgain` equal to the order's own answer for a delivered, cancelled, active and re-delivery order and for a suspended restaurant; a restaurant in test mode; a full page takes the same number of queries as a page of one.
- `categories.spec.ts`: the select shows the saved drawing, saves another, and shows a refusal; renaming a category with an unknown code sends no `drawing`.

## Stopped at

Built and reviewed; the panel's browser test runs in the draft pull request's CI, since the session's machine has no browser.

## Evidence

- Red phase: 12 of the 17 server tests of the two files failed for the missing field, migration and lines before the code. The panel's spec was written with the page and first ran in CI.
- `node scripts/verify.mjs --changed` in the cloud: the contract, format, Dart analysis and Dart tests passed; the server 2908 of 2909 and the Flutter tests all but one of `core_auth`. The two that failed (`captain-offboarding.test.ts` past its 5 s, `session_test.dart` on a timing) are not of this slice, ran while two reviews shared the machine, and passed when run again alone. The web step needs Chromium, which that machine does not have: `verify.mjs lint` and the web apps' builds and unit tests passed on their own.
- `scripts/local-run.mjs`: `cycle` passed whole (the ledger's 18 checks too). Over HTTP: a drawing chosen, an unknown one refused with `invalid_value`, a body without it keeps it, the customer's list answers it, and the delivered order comes back in «طلباتي» with its lines and `orderAgain`.
- Review: `reviewer` (high): one minor finding, a rejected and a failed order had no test, fixed. `security-reviewer` (xhigh): no findings.
- Not seen: the select on the rendered page, by a person or the `critic`. The page is unstyled.

## Before deploying

One migration, backward compatible. The server before **any** customer app built after this merge, D.18b's and D.18c's included: «طلباتي» does not load from an older server.

## To check on staging

In «التصنيفات», each of the eight names shows its drawing; give one to a category that has none. A new category gets its drawing after it is added.

## Notes for the next session

- The plan was critiqued by a fresh `reviewer` (high) on 2026-12-27: no blocking finding, five to fix, two minor. Fixed here: the customer test the new client breaks and the wider deploy order; where the fill is tested; an unknown code in the panel; CU §12.3 left to D.18e; the staging check. In D.18e: how far back the rail reads. The size: accepted by the owner.
- Built on `feat/home-screen-server`: another session had started on `feat/home-server`, on the owner's machine, and pushed nothing.
- In the Dart client the panel's removed lines now share the history's line model: the generator names one class for two equal shapes. No app reads the panel's.
- The food drawings themselves are D.18b's. Until D.18d nothing shows them.
- `GET /v1/customer/restaurants?home=true` and `GET platform` already answer everything else the drawing shows: categories, free delivery, state, rating, favourite, sections, banners, the platform's hours. Filtering happens on the phone.
- Out of scope: the customer account channel (backlog, server gaps). The home follows each active order's own channel.
