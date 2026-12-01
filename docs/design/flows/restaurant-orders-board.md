# Restaurant: orders board and receiving

Step: 5 Polish, 2026-12-01: the library v0.7.0 published; the 17 restaurant components built on the restaurant file's components page; the 17 screens of the batch rebuilt from published and local instances on its «📋 Orders board» page (phone, tablet landscape, Windows), each with its Docs card; the page audit at 0 except the white text on the orange ring prompt, which waits for the owner (Open points). Next: the owner's decision on that contrast, then the «Text 130%», 360 and 430 checks, the prototype and the annotations.

Batch 1 of the restaurant app (owner, 2026-12-01). The owner's batch method: each batch of related screens starts with a study of every server route, field, state and real-time event it uses, so the design uses all the data the server gives; then the analysis and a recommended direction in chat; the owner picks and edits; Claude draws by the flow method ([`../README.md`](../README.md), How design work runs); the batch is coded only once all of it is approved. The eight batches, in order (owner approval 2026-12-01): 1 orders board and receiving, 2 order exceptions, 3 status and hours, 4 menu, 5 setup, team and support, 6 history, reports and ratings, 7 money, 8 the owner web portal.

## Analysis

### Sources

- Spec: RA §4.1 platforms, §4.3 real time, §4.4 alert levels, §4.7 unstable internet, §4.8 formatting, §6 navigation and banners, §7.1–7.2 the states and the status pill, §8.1–8.11 the orders, §16 notifications and sounds, §18 server commands.
- Server: `apps/server/src/modules/ordering/merchant-orders.controller.ts` and the OpenAPI document (`packages/api-schema/openapi.json`); the outbox relay (`ordering/outbox-relay.ts`) and the restaurant state relay (`notifications/restaurant-state-relay.ts`) on the `merchant:{restaurantId}` channel.
- The functional, unstyled screens: `apps/merchant/lib/src/board/` and `receiving/`; about 80 of their strings are already in `packages/core_l10n/lib/src/arb/app_ar.arb`.

### Who and where

A cashier or an owner in a busy, noisy kitchen, often with busy hands, glancing from two metres at a tablet on the counter, a Windows computer at the till or a phone in a pocket. Every glance must answer: what is new, what is late, which button now. So time is the main visual element, one main button per card, colour never the only signal, and one tap accepts with the default prep time.

### Screens and states

| #   | Screen              | States                                                                                                                                                                                                                                                 |
| --- | ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 1   | Shell               | Top bar (name, status pill in eight states, connection dot, support); up to two banners and a counter (RA §6.3); phone bottom navigation, rail at 840 dp and on Windows                                                                                |
| 2   | Board               | Phone tabs, four columns at 840 dp and wider; counts and late counts per column; loading, empty column, no orders today, offline                                                                                                                       |
| 3   | Order card          | New (auto-cancel countdown, red after 3 min), preparing (countdown, then «متأخر {د} د»), ready (waiting for a captain, captain on the way, captain waiting, pickup request), with the captain (time since pickup, the dispute link for 10 min); badges |
| 4   | New order ring      | One order, a stack with a counter, «تأخرتم في الرد» after 3 min; closed by another device, the customer, the auto-cancel, operations' accept or reject                                                                                                 |
| 5   | Accept              | Chips 10/15/20/30/45, − and + by 5, from 5 to 90; the default (plus busy-mode minutes) preselected; «قبول — {د} د»; sending and conflict                                                                                                               |
| 6   | Reject              | Three reasons; «صنف غير متوفر» asks for items and «حتى الغد» or «حتى أعيده»; «المطعم مغلق» warns; «ضغط طلبات» offers busy mode or «إيقاف 30 د»                                                                                                         |
| 7   | Order detail        | Header, customer (first name and neighbourhood only), items, money (items value for all; commission, restaurant-funded discount and net for owners; test order), captain, timeline, actions by state, «تحتاج وقتاً أطول؟ اتصل بالعمليات»               |
| 8   | «الطلب جاهز»        | No undo; «لماذا أضغط «الطلب جاهز»؟»                                                                                                                                                                                                                    |
| 9   | Pickup request ring | Captain, amount, currency lines, base equivalent; «تأكيد الاستلام», «المبلغ غير صحيح», «الطلب غير مكتمل»; 60-second auto confirmation; closed by another device                                                                                        |
| 10  | Dispute             | Currency lines prefilled with the captain's, before the pickup and up to 10 min after it                                                                                                                                                               |
| 11  | Call the captain    | Android dialer; Windows shows the number in a dialog                                                                                                                                                                                                   |
| 12  | Passing messages    | About 12 chimes (captain arrived, waiting 10 min, prep late, auto-cancelled, customer cancelled, captain changed…)                                                                                                                                     |
| 13  | Conflicts           | «قُبل الطلب من جهاز {الاسم}», «أُلغي الطلب قبل وصول قبولك»                                                                                                                                                                                             |
| 14  | Offline             | The red bar on every screen and one chime after 30 seconds                                                                                                                                                                                             |

Not in this batch: the edit, cancellation, item-report and emergency-stop dialogs (batch 2), though their badges show on the card here; the status sheet (batch 3), though its pill is in the top bar here; the restaurant sign-in, which links to the customer file's screens and adds only the Windows pairing and the operations code (batch 5).

### Server routes and data

| Route                                                                                        | Gives                                                                                                                                               | Where                 |
| -------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------- |
| `GET /v1/merchant/orders`                                                                    | The active orders and `prepTime` (options, step, floor, ceiling, default)                                                                           | Board, accept         |
| `GET /v1/merchant/orders/{orderId}`                                                          | The order and its timeline                                                                                                                          | Detail                |
| `POST …/accept {prepMin}`, `…/reject {reason, items[], busyExtraMin?, pauseMin?}`, `…/ready` | The order as it is now                                                                                                                              | Accept, reject, ready |
| `POST …/pickup/confirm`, `…/pickup/dispute {receivedLines}`, `…/pickup/incomplete`           | The order as it is now                                                                                                                              | Pickup, dispute       |
| `POST …/captain-call`                                                                        | The captain's phone, recorded                                                                                                                       | Call                  |
| `GET /v1/merchant/restaurant/status`                                                         | State, pause source and end, closes and opens at, busy mode, active orders and the limit, holiday, the pause and busy choices                       | Pill, banners         |
| `GET /v1/merchant/status`                                                                    | `serverTime`, to correct every countdown                                                                                                            | Timers                |
| `GET /v1/merchant/emergency-stop`, `GET /v1/merchant/platform`                               | Emergency stop; update need, maintenance                                                                                                            | Banners               |
| `GET /v1/merchant/auth/session`                                                              | Role (owner or cashier) and name                                                                                                                    | What each role sees   |
| `POST /v1/merchant/realtime/token`, channel `merchant:{restaurantId}`                        | About 25 order events (placed, accepted, assigned, captain arrived, pickup requested, picked up, edited, cancelled…) and `restaurant.state_changed` | Live board            |

The order's fields and where they show: `number`, `placedAt` (card head); `testOrder`, `redeliveryOf` (badges); `autoCancelAt`, `acceptAlertAt` (the new card's countdown and its turn to red); `acceptance.prepDueAt` (prep countdown), `acceptance.byOperations`, `acceptance.deviceName` (badge, timeline); `customer.firstName`, `customer.neighbourhood`, `note`; `lines[]` (quantity, name, options, note, line total); `itemsValue` and `owner.*` (rate, commission, discount share, net); `captainTrack`, `captain` (first name, vehicle), `captainArrival` (captain line, waiting timer); `itemReport`, `edits[]`, `cancellation` (badges; their dialogs in batch 2); `pickup.request` (amount, lines, base equivalent, `confirmBy`, who closed it); `pickup.disputeUntil`, `pickup.readyNotPressed`.

### Errors and limits

409 `order_state_changed` with the order as it is now (the app explains what happened); 409 `pickup_already_disputed`, `currency_not_accepted`; 400 `invalid_prep_time`, `unknown_reason`, `invalid_lines`; 422 `idempotency_key_reused`. Every command carries an idempotency key and its button shows «جارٍ الإرسال…» while waiting (RA §4.7).

### Data the spec asks for and the server does not send yet

Drawn as the spec says; added by a small read-only server slice before the batch is coded (owner, 2026-12-01).

1. The captain's photo (RA §8.9, the pickup prompt): the order DTO says it comes with its slice.
2. The captain's ETA to the restaurant, «يصل خلال {د} د» (RA §8.1): computed for the customer and the captain's map, not sent to the restaurant.
3. The unanswered-order count of the business day, «طلبات دون رد اليوم: {العدد} من {الحد}» (RA §8.3): neither the board nor the status route has it.
4. The preset notes the customer picked (RA §8.4): only the free note is sent.
5. The full timeline (RA §8.4): it has placed, accepted, picked up and the end; it lacks ready, captain arrived, pickup requested, and who did each step from which device.
6. The items value in the restaurant's other pickup currencies (RA §8.4): the equivalent exists only on the pickup request.

## Directions

| Direction        | Idea                                                                                                                                                                                                        | What it changes in components                                     | Risk                                           | Owner's decision and date |
| ---------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------- | ---------------------------------------------- | ------------------------- |
| A «شاشة المطبخ»  | Time is the hero: a time bar on the card's top edge drains in the column's colour and turns red; large number and countdown; one wide main button; the new order a full orange screen with a countdown ring | Order card, time bar, countdown ring, column header, ring prompts | Dense cards on a phone                         | Draw it (2026-12-01)      |
| B «زر واحد كبير» | The action is the hero: large calm cards, half of each card is its button, details in the detail screen                                                                                                     | Large card                                                        | Fewer cards on a tablet, lateness less visible | Not drawn (2026-12-01)    |
| C «تذكرة المطبخ» | Each card a paper kitchen ticket, toothed edge, moving along a ticket rail                                                                                                                                  | Ticket card, decoration                                           | More decoration, more empty space on a phone   | Not drawn (2026-12-01)    |

«الطلب جاهز» stays one tap as RA §8.8 says (Claude's recommendation; the owner asked about a slide and the comparison is drawn): one tap is fastest in a busy kitchen, works the same with touch and a mouse, and pressing early is already allowed, so a mistaken tap costs little; a slide prevents mistakes but is slower, hard with wet hands, odd with a mouse on Windows, and changes the spec. The owner chose one tap (2026-12-01).

## Choice

Direction A «شاشة المطبخ», chosen by the owner on 2026-12-01; B and C were not drawn. «الطلب جاهز» stays one tap (RA §8.8); the slide option stays on the Explorations page marked «Not chosen». The owner approved the list of parts below on 2026-12-01, which approves the new shared components.

The bottom navigation: five designs were drawn and the owner chose design 1, his own reference image, to be matched exactly (2026-12-01). Its geometry was measured from the reference (1804 × 510 px): lobe radius 195, lobe spacing 331, neck half-height 145.5 joined by tangent concave arcs, a stone halo of 223.5 at the lobes and 178.5 at the necks (`#E3DFD8`, now `bg/halo`), ivory circles of radius 140 and the selected orange one of 160.5, icons at about 60 % of their circle. No labels: the page name is for the screen reader and a long-press tooltip.

| `Draft/…` element                             | Decision | Registry match                                            | Layer      | Approved   |
| --------------------------------------------- | -------- | --------------------------------------------------------- | ---------- | ---------- |
| Status bar                                    | Reuse    | `Mobile/Decor/Status bar`                                 | Mobile     | 2026-12-01 |
| Badge, stack counter                          | New      | `Core/Badge` (Count tone for counts)                      | Core       | 2026-12-01 |
| Order status pill in the detail               | New      | `Core/Order status`                                       | Core       | 2026-12-01 |
| Time bar                                      | New      | `Core/Progress bar`                                       | Core       | 2026-12-01 |
| Countdown ring                                | New      | `Core/Countdown ring`                                     | Core       | 2026-12-01 |
| Prep time chips, currency lines               | New      | `Core/Chip`                                               | Core       | 2026-12-01 |
| «حتى الغد / حتى أعيده»                        | New      | `Core/Segmented`                                          | Core       | 2026-12-01 |
| Captain avatar                                | New      | `Core/Avatar` (Photo, Initial, Empty)                     | Core       | 2026-12-01 |
| Connection dot                                | New      | `Core/Connection status`                                  | Core       | 2026-12-01 |
| Timeline rows                                 | New      | `Core/Timeline item`                                      | Core       | 2026-12-01 |
| Order line                                    | New      | `Core/Order line` (Photo, no photo, missing photo)        | Core       | 2026-12-01 |
| Items value, money lines                      | New      | `Core/Money row`                                          | Core       | 2026-12-01 |
| Column tabs                                   | New      | `Core/Tabs/Tab`, `Core/Tabs`                              | Core       | 2026-12-01 |
| Detail sections                               | New      | `Core/Section card`                                       | Core       | 2026-12-01 |
| Windows dialog shell                          | New      | `Core/Dialog`                                             | Core       | 2026-12-01 |
| Bottom navigation                             | New      | `Mobile/Bottom navigation` (the wave) and its Item        | Mobile     | 2026-12-01 |
| Navigation rail                               | New      | `Mobile/Navigation rail` and its Item                     | Mobile     | 2026-12-01 |
| Pinned «الطلب جاهز» bar                       | New      | `Mobile/Action bar`                                       | Mobile     | 2026-12-01 |
| Customer note box                             | Extend   | `Core/Inline message` (icon exposed for swapping)         | Core       | 2026-12-01 |
| Buttons, fields, choice, list rows on Windows | Extend   | Hover and Focused states                                  | Core       | 2026-12-01 |
| Drawn stand-in icons                          | Extend   | 13 Solar icons in `Core/Icon/*`                           | Core       | 2026-12-01 |
| Order card                                    | New      | `Restaurant/Order card`                                   | Restaurant | 2026-12-01 |
| Captain line                                  | New      | `Restaurant/Captain line`                                 | Restaurant | 2026-12-01 |
| Board column and header                       | New      | `Restaurant/Board column`                                 | Restaurant | 2026-12-01 |
| App bar                                       | New      | `Restaurant/App bar`                                      | Restaurant | 2026-12-01 |
| Restaurant status pill                        | New      | `Restaurant/Status pill`                                  | Restaurant | 2026-12-01 |
| New order and pickup prompts                  | New      | `Restaurant/Ring prompt` (phone full screen, wide dialog) | Restaurant | 2026-12-01 |
| Prep time chooser                             | New      | `Restaurant/Prep time chooser`                            | Restaurant | 2026-12-01 |
| Pickup amount                                 | New      | `Restaurant/Pickup amount`                                | Restaurant | 2026-12-01 |
| Detail hero                                   | New      | `Restaurant/Order hero`                                   | Restaurant | 2026-12-01 |
| Reject sheet content                          | New      | `Restaurant/Reject sheet content`                         | Restaurant | 2026-12-01 |

New foundations (library v0.7.0): `bg/success`, `bg/error`, `bg/neutral`, `bg/inverse-subtle`, `bg/halo`, `bg/hover`, `border/brand`; primitives `alpha/sand-50-28`, `stone/200`, `alpha/blue-900-08`; effect styles `Shadow/Card`, `Shadow/Floating`, `Shadow/Dialog`. Photos: generated sample photos (the captain, six dishes) live in the restaurant file as `sample…` and in the library on `Core/Avatar` and `Core/Order line`; the apps get real photos from the server.

## Figma

- File «FOX DROP — Restaurant app» `dY85b43F8IjxXYzKZR1M6N` in folder `02 Restaurant` (`700480550`), created 2026-12-01 with the pages «📘 Cover», «📖 Read me», «🧩 Restaurant components» and «🧪 Explorations». Only the FOX DROP library is added; the UI kits and the team's sample library were removed.
- «🧪 Explorations» (`5:18`): the card «Docs/Direction A» (`18:864`); section «… · الهاتف» (`8:34`): the board on the Preparing tab (`8:35`), the new order ring (`9:140`), the order detail as the owner sees it, full scroll (`10:148`), the pickup request ring (`11:175`), the reject sheet over the ring (`12:259`), the tap or slide comparison for «الطلب جاهز» (`13:266`); section «… · ويندوز» (`15:312`): the board at 1366 × 768 (`15:313`) and the new order dialog over it (`16:614`); section «Draft kit · بطاقات الطلب» (`7:2`): ten `Draft/Restaurant/Order card/…` components, one per card state, and `Draft/Restaurant/Reject reasons`.
- New elements are named `Draft/…`; the motorbike, bell, menu, status, signal and battery icons are drawn stand-ins until Solar icons are added at the polish step. The tablet and the remaining states are drawn at the polish step, after the choice.
- Audit: not run, the Explorations page is exempt (rules.md, Explorations).

### Polish (2026-12-01)

- Restaurant components (page «🧩 Restaurant components» `5:17`), each in its section with an Arabic Doc frame: `Restaurant/Status pill`, `Restaurant/Captain line`, `Restaurant/Board column header`, `Restaurant/Pickup amount`, `Restaurant/Prep time chooser`, `Restaurant/Order card` (10 states), `Restaurant/Order hero`, `Restaurant/App bar`, `Restaurant/Ring prompt`, `Restaurant/Reject sheet content`, `Restaurant/Dispute sheet content`, the five `Restaurant/Detail content/*` swapped into `Core/Section card`, and `Restaurant/Captain number` for Windows. Keys in the registry.
- The prep time chooser became a stepper with the chosen time large between − and +, and the five chips under it: seven 48 targets in one row do not fit 358.
- Screens (page «📋 Orders board» `29:9`), every one built from published library instances and local restaurant components, with a `Docs/<code>` card under it: RA-B1-01 board on Preparing, 02 board on New, 03 empty, 04 offline, 05 loading, 06 new order ringing, 07 late, 07R reject sheet, 08 detail, 09 detail scrolled, 11 pickup request ringing, 12 dispute sheet; RA-B1-T1 tablet board (1280 × 800); RA-B1-W1 Windows board, W2 new order dialog, W3 pickup dialog, W4 captain number dialog (1366 × 768).
- The tablet is drawn in landscape: at exactly 840 dp in portrait, four columns would be about 170 wide, too narrow for the card (Open points).
- Text layers outside instances carry their `core_l10n` keys or a `new:` proposal: `new:merchantBoardEmptyHint` «تصلك الطلبات الجديدة هنا وترنّ على هذا الجهاز», `new:merchantCaptainNumberHint` «اتصل من هاتفك. يظهر الرقم هنا فقط، ويُسجَّل الاتصال في سجل الطلب.»; sample data is named `sample…`.
- Audit (2026-12-01): the flow page and the components page at 0 for every check except `lowContrast` 16 on each, all the white text on the orange `Restaurant/Ring prompt` (2.79:1).

## Reviews

| Date | Who | What was approved | Version-history checkpoint |
| ---- | --- | ----------------- | -------------------------- |

## Open points

- Owner decision: the new order ring prompt puts white text on `bg/brand` (2.79:1), like the primary button the owner accepted, but rules.md allows that only for the button. Either extend the exception to the ring prompt, or darken its ground to orange/700 (`#C2410C`, 5.2:1) with a new `bg/brand-strong` token.
- Owner decision: the tablet in portrait at 840 dp gives four columns about 170 wide; keep four columns from 840 (RA §6.2) or switch to columns from 1024 and tabs below.
- Before «Ready for dev»: the «Text 130%», 360 and 430 copies, the prototype links, the Dev Mode annotations, and the designer's review is not required for the restaurant app.

- The library's `Display/L` text style stopped importing by key into the restaurant file during the session (`Unable to create style`), after it had imported once; the other styles import. Check the library's publish state before the polish step.
- Bound colour paints ignore a paint opacity set by script (the column tint and the ring track were fixed with node opacity or another token); the polish step needs real tokens for a translucent track and the column tint.
- A strong green and a strong neutral fill do not exist (`border/success` and `border/strong` stand in for the ready and with-captain time bars); likewise a strong red fill (`text/error` stands in). The polish step proposes the status tokens.
