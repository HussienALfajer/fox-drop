# Phase 4: Grey wireframes

**Role since 2026-12-06 (owner):** these wireframes are a checklist of states, texts and behaviour decisions, not a layout to follow. A flow's layout is studied again when the flow is designed ([`README.md`](README.md)); the decisions on behaviour, money and texts below stand.

Part (a), sign-in and the customer app, approved by the owner on 2026-12-02. Part (b), the restaurant app and the owner portal, approved on 2026-12-03. Part (c), the captain app, approved on 2026-12-04 page by page, then reviewed again by two captain personas and a full prototype run. Part (d), the admin panel, approved on 2026-12-04 page by page after its evaluation. Grey screens fix what each screen holds, in what order, in every state; looks (colour, font, icons, shape, motion) come in phases 5 and 8.

## Plan (owner, 2026-12-02)

- **Tool:** Figma, team «Fox Drop», folder [«05 Wireframes»](https://www.figma.com/files/team/1708275830771190608/folder/703059231), one file per part. The archived files and the old library are never opened or added.
- **Frame:** 360 × 800 (Syria's most common phone screen, 12 %; four of the top six sizes are 360 wide); key screens checked at 360 × 640 and 393 × 873. Web: 1440 plus the phone layout.
- **Scope:** sign-in and one order's journey per party with every state and exception (the 17 fail points), plus one representative screen per repeated pattern.
- **Partners:** none for now; an expert evaluation only. The partner test script (30 to 40 minutes over WhatsApp video, 3 to 5 tasks, think-aloud) waits for phase 8.

## Part (a): sign-in and the customer app

File: [04 Wireframes — A · Sign-in + Customer](https://www.figma.com/design/rZXVMeuWJA2TYYPZ0NBnbc). Each frame has its label above and English notes below (behaviour, spec section, texts marked «proposed»).

| Page                       | Frames                                                                                                                                      |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| 01 Sign-in (shared)        | SI-A phone (6), SI-B limits and failures (6), SI-C code and profile (6), SI-D restaurant and captain variant with the operations code (3)   |
| 02 Location                | LO-1 … LO-11: first launch, permission, service off, no fix, map pin, zoom, tiles failed, outside the zones                                 |
| 03 Browse and item         | Home (guest, signed in, collapsed, loading, offline), point picker, search start and results, restaurant open and closed, item sheet        |
| 04 Cart and checkout       | Cart (6 states), checkout (5), the send sequence: far pin, review sheet with countdown, notifications, sending                              |
| 05 Order live              | Map with a sheet in every stage, details, captain change and delay, edited order, offline, map failed, cancel and help sheets, door ping    |
| 06 Order finished          | Rating, delivered, rejected, cancelled, failed, report a problem, report status                                                             |
| 07 Account, gates, banners | Guest invitation, orders, account, forced update, maintenance, dues and office, outside hours, not found                                    |
| P Prototype flows          | F1 a guest's first order to rating, F2 sign-in with mistakes, F3 first launch, F4 and F4b problems, F5 staff sign-in, F6 home with an order |
| 08 Size checks             | 10 key screens at 360 × 640 and 393 × 873                                                                                                   |

## Method

- **Grey only:** greys, one dark for the main action, Noto Sans Arabic (Android's own Arabic font) so line heights are real. Real Arabic content with Western digits, invented Azaz restaurants and dishes, a long variant in every list.
- **Right to left:** rows run from the start side; back arrows point right; steppers mirror, digits never. Phone numbers, codes, order numbers and amounts are their own left-to-right element: inside an Arabic sentence they display out of order otherwise (found while drawing).
- **Evaluation:** three fresh evaluators who did not draw the screens, each alone: Nielsen's ten heuristics with the 0 to 4 severity scale; a cognitive walkthrough of six tasks per persona; an Arabic, right-to-left and low-literacy check with the 17 fail points. Every 3 and 4 was fixed before the owner's review.
- **Prototype check:** an automated audit (every frame reachable, no broken or cross-flow link) and a run in the browser of F1 end to end and F6.

## Evaluation

| Evaluator                  | Findings | Severity 4 | Severity 3 |
| -------------------------- | -------- | ---------- | ---------- |
| A heuristics               | 34       | 0          | 9          |
| B cognitive walkthrough    | 30       | 1          | 5          |
| C Arabic, RTL, fail points | 42       | 0          | 5          |

Fail points: F2, F4, F7, F10 adequate; nine partial, now closed or sent to a spec decision below; F8, F9, F16, F17 correctly show nothing to the customer. After merging duplicates, 13 problems were severity 3 or 4:

| Problem                                                     | Fix                                                                                    |
| ----------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| What to prepare at the door in another currency (4)         | The chosen «سأدفع بـ» currency leads, large; the change rule goes to the F13 `/spec`   |
| Totals that did not add up (live order, edited order, cart) | One money block with fee, discount and total everywhere; edits recompute               |
| The currency sign changing side                             | Every amount and phone number is a left-to-right element («295 ₺», «−30 ₺»)            |
| Time units «د», «ث» unreadable for low literacy             | Full words on status and wait lines; «د» only on dense cards                           |
| A guest's typed address replaced after sign-in              | The typed address is kept; banner «لم يُرسل طلبك بعد»                                  |
| Disabled confirm with its reason far away                   | The reason repeated under the button                                                   |
| WhatsApp sending down: no way out                           | «رقمك وسلتك محفوظان» and support buttons; the missing fallback stays a spec gap (F1)   |
| Maintenance hides the running order                         | The active-order bar on the maintenance screen                                         |
| Failed delivery silent about money                          | «لم تدفع شيئاً لهذا الطلب»; a fake outcome shows the dues banner                       |
| Pin placing is a guess on the map                           | Zoom buttons, the zoom hint as an instruction, a landmark search (spec decision below) |
| Edit banner hard to read                                    | One banner naming removed and changed lines, the item-unavailable banner cleared       |
| Cancel warning cut short                                    | The full CU §11.4 text                                                                 |
| The add row below the fold at 360 × 640                     | Pinned at the bottom of the item sheet                                                 |

The prototype run added: long screens shown tiny (now scrolling phone-size frames with the bars fixed), back and close buttons inert (now 41 go back), two unlinked buttons, and cart numbers that did not match checkout.

## Owner decisions (2026-12-02)

- **Messages by scope:** an input error under its field; an action's result in a card in the screen; the app's state (internet, maintenance, emergency stop) as the top bar.
- **Home:** a collapsing header (point, bell, a panel-managed promo with a target) that folds away leaving the search; categories as an image with a word; each section scrolls sideways with the next card peeking, then «كل المطاعم» vertically; default order: header, active-order card, banners, «اطلب مرة أخرى», categories, restaurant sections, all restaurants (the panel can reorder). The active-order card shows the stage bar, time, items, cash total and the captain, with «تتبع الطلب»; the compact bar appears only after the card scrolls away. No distance on cards; «يبعد 2.4 كم» on the restaurant page. No main and sub categories in V1; filter chips after pilot data.
- **Search:** «بحثت عنه سابقاً» plus «الأكثر بحثاً في أعزاز» (6 to 8 terms, last 7 days, only with results here, the panel can hide a term).
- **Cart:** item pictures; «−» becomes a bin at quantity 1 with an undo snackbar; «تعديل» kept, the whole line tappable; «أضف المزيد من {المطعم}» under the last item; a summary card; the item count on «متابعة».
- **Checkout:** note chips scroll sideways; time kept as «الوقت المتوقع 35 إلى 45 دقيقة (تقديري)» with «يتأكد الوقت بعد قبول المطعم لطلبك»; the button becomes «إرسال الطلب — {المجموع}» and opens «راجع طلبك قبل الإرسال»: address, notes, time, total in the chosen currency, item count, «كل شيء صحيح · أرسل (5)» counting down 5 s and pausing on any touch, «تعديل الطلب». The order is created only at 0 or on the tap.
- **Live order:** a map for the whole order with a sheet (collapsed, half, full). Preparing: a still map with the restaurant and home; captain assigned: a dotted route to the restaurant, 30 s updates; picked up: live every 10 s; at the door the sheet opens with the amount. «اتصال بالكابتن» stays from pickup. Stage looks and animation in phase 5, light and honouring «reduce motion».
- **Masked calls:** stay V2. A research note (kept with the session notes, outside the repository) found that a phone-call bridge through a licensed Turkish provider works without the customer's internet; it needs a Turkish contract holder first. In V1, a no-poaching clause in captain and restaurant contracts.
- **Bottom bar:** its form is settled in phase 5, reopened on 2026-12-06.

## Texts settled in part (a)

Written into CU Appendix B and C where they belong; the rest is on the frames, marked «proposed».

- **Location failures (D7 9a):** «لم تسمح للتطبيق بمعرفة موقعك» · «لا مشكلة، اختر مكان التوصيل على الخريطة.»; «خدمة الموقع متوقفة» · «شغّلها بالزر أدناه، أو اختر مكان التوصيل على الخريطة.» · «تشغيل خدمة الموقع»; «تعذّر تحديد موقعك الآن» · «قد تكون الإشارة ضعيفة داخل المبنى. اقترب من نافذة وحاول مرة أخرى، أو اختر على الخريطة.»; «تعذّر تحميل الخريطة» · «يمكنك استخدام موقعك الحالي.»; «قرّب الخريطة حتى تظهر الشوارع، ثم ضع الدبوس على الباب».
- **Config gaps (D7 9b):** «لا يمكن الطلب من {المطعم} الآن» · «نعمل على إصلاح ذلك. جرّب مطعماً آخر أو عُد بعد قليل.» · «مطاعم أخرى»; exchange rates missing: «تعذّر حساب المبلغ بالعملات الأخرى الآن» · «سنحاول مرة أخرى بعد قليل.» · «إعادة المحاولة».
- **Outcome-change pushes (D7 9c), replacing the server's drafts:** «راجعنا طلبك #{رقم}، والنتيجة الآن: {السبب}» · «راجعنا طلبك #{رقم}، وسُجّل أنه سُلّم إليك» · «راجعنا طلبك #{رقم}، وأُلغي المبلغ المطلوب منك عنه».
- **Sign-in:** «تأكد من الرقم، أو استعمل رقماً عليه واتساب.» · «لحماية حسابك، نرسل عدداً محدوداً من الرموز كل ساعة.» · «لديّ الرمز» · «قد تكون خدمة واتساب متأخرة. رقمك وسلتك محفوظان.» · «متابعة إلى طلبك».
- **Order and door:** «لم يُرسل طلبك بعد» · «جهّز المبلغ بفئات صغيرة (فراطة) إن أمكن» · «سآتي الآن» (replaces «أنا قادم») · «بانتظار وصول الكابتن إلى المطعم».

## Rules for the build

- Amounts, phone numbers, codes and order numbers render as isolated left-to-right runs; a golden test per amount style.
- Chips may look 36 tall but take a 48 touch area.
- The map fits the route into the area above the sheet.
- At 360 × 640 the cart button, the active-order bar and the tab bar take about 30 % of the screen: they become compact together (phase 5 kept the rule; the compact form is drawn in phase 7).
- Timed prototype steps pause in a hidden browser tab; on a phone they run.

## Follow-ups

Spec edits the owner approved here, applied with the screens they shape:

- CU §4.6 and AP §4.7: durations in full words on status and wait lines.
- CU §6.1: the home active-order card and the compact bar's new rule. CU §8.1 and AP §9.11.2: the home header promo slot. CU §8.3 and the panel: «الأكثر بحثاً». CU §9.1: the distance on the restaurant page.
- CU §10.1: the bin at quantity 1 with undo, «أضف المزيد». CU §10.3: «الوقت المتوقع … (تقديري)». CU §10.7: the review sheet and its countdown.
- CU §11.3 and decision U12: the map from acceptance with per-stage updates.
- Two renames across CU, CA, AP, `app_ar.arb` and `docs/code`: «تأكيد الطلب» → «إرسال الطلب» and «أنا قادم» → «سآتي الآن» (gender-neutral). The texts not yet in the spec (review sheet, door, cart, search) join CU Appendix B with them.
- `/spec` before the build: the change rule at the door (F13, with D8's code-for-change); the map's landmark search (admin-managed landmarks).
- Server: the three outcome-change texts in `content/notification-templates.ts`; `signInTryLater` plural (backlog).
- V2 masked calls: the owner decides the Turkish contract holder and asks Verimor and KobiKom for quotes; then a call test from Azaz across networks and a `/spec`.

## Part (b): restaurant app and owner portal

File: [04 Wireframes — B · Restaurant + Owner portal](https://www.figma.com/design/JEK6aES4M3GAly6JvUtVsg), same method and helper library as part (a). Frames (owner, 2026-12-03): the phone at 360 × 800 for every restaurant screen; the board, the ring and the pickup also on an Android tablet at 1280 × 800 landscape and on Windows at 1366 × 768, with the minimum Windows window of 600 × 500; the portal at 1440 and 360, its shell, board and statement checked at 1024 and 800, and the statement as an A4 page.

| Page                         | Frames                                                                                                                                                                       |
| ---------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| RA 01 Sign-in and activation | Refusals, sign-in limits in the restaurant's voice, Windows pairing, naming the device, owner terms, signed out, terminated (7)                                              |
| RA 02 Device check           | First-run wizard, a failing step with its screenshot specification, still failing with fallbacks, volume, test ring, verdicts, re-run lists (10)                             |
| RA 03 Shell and board        | Four phone tabs, loading, empty, offline, banners, «المزيد» for owner and cashier, tablet and Windows boards (11)                                                            |
| RA 04 New order and reject   | The ring over any screen, 30 minutes chosen, owner block, 3 minutes, three waiting, offline, results, silent owner strip, lock screen, reject, item unavailable, tablet (15) |
| RA 05 Order detail           | Owner and cashier detail, late, ready help, captain waiting, item ran out, edit and cancel rings (9)                                                                         |
| RA 06 Pickup                 | One and two currencies, wrong amount, not ready or short, after a dispute, outcomes, redelivery, after pickup, tablet (9)                                                    |
| RA 07 Status                 | Status sheet, own pause, open-ended pause confirm, locked, auto-pause, busy and full, cashier view, owner hours (8)                                                          |
| RA 08 Menu, owner, settings  | Menu availability, turn off, offline, owner account, staff and devices, pairing code, this device, sign-out, support (9)                                                     |
| RA 09 Gates                  | Maintenance with running orders, forced update, owner-only page, emergency stop, test mode, update available (6)                                                             |
| OP 01 Sign-in and shell      | Phone and code steps, cashier refused, session ended, phone, «المزيد», the 800 rail (7)                                                                                      |
| OP 02 Account and statements | Summary, four balance states, weekly statement (desktop, phone, A4), list, receipt, inquiry, export states, phone summary, complaint line (11)                               |
| OP 03 Board and order        | Live board, offline with no receiving device, order detail and outcome, phone, problem panel, history (7)                                                                    |
| OP 04 Status and other       | Status popover, hours with the long-pause confirm, menu, staff and devices, terms, terminated, banners (7)                                                                   |
| P Prototype flows            | R1 activation, R2 rush, R3 order to pickup with a wrong amount, R4 auto-pause, R5 offline accept, P1 portal order, P2 statement, P3 phone                                    |
| Size checks                  | 10 key screens at 360 × 640 and 393 × 873, Windows 600 × 500, the portal at 1024 and 800                                                                                     |

### Evaluation (part b)

Two rounds before the owner's review, both by agents that did not draw the screens.

1. **Expert evaluation**, as in part (a): heuristics (34 findings), a cognitive walkthrough of seven tasks (35) and Arabic, right to left and fail points (45). No severity 4; ten severity 3 after merging, all fixed: the most urgent new order first, what silence means on the pickup countdown, the dispute sheet prefilled with the captain's currencies, the next order guarded after an accept, direction words on every statement line, the consequence on the no-device banner, offline accept wording, fallbacks when a device-check step fails, the correction label's direction and sample money that did not add up. Fail points F3, F4, F5, F8 and F9 adequate; F6, F7, F15 and F17 partial, F15 and F17 now drawn.
2. **Persona review** asked by the owner after his page-by-page approval: a cashier and the owner each walked a shift and a week through every frame (35 and 40 findings), and all eight prototype flows were run in the browser in both roles (13 findings: steps that did not match between frames, text cut on the phone). All applied, with the twelve decisions below.

Prototype: 36 frames, 33 links, 8 flows; the audit finds every frame reachable and no broken or cross-flow link.

### Owner decisions (2026-12-03)

- **Ring:** full screen on phones with the prep-time chips (10 · 15 · 20 · 30 · 45 minutes, «−» beside 10 and «+» beside 45) and «قبول — {المدة} دقيقة» fixed at the bottom; a large panel on tablet and Windows. Countdowns are a clock, a shrinking bar and a word. The owner's commission, discount share and net sit under the items value. «صنف غير متوفر» on the ring accepts the rest and asks operations to offer the customer removal or a substitute.
- **Items:** one line per item with its image (cached menu image, placeholder if none) and the quantity in a box, quantities above 1 stronger, everywhere including board cards; board cards show three lines then «+{n} أصناف أخرى».
- **Preparing:** one-time «+5 · +10 دقائق» per order, telling the customer and operations; after that, a call. «الطلب جاهز» waits 5 seconds with «تراجع» before it is sent. An open item report disables «جاهز» until operations decide.
- **Pickup:** one large line per currency with the base equivalent and today's rate; «يقول الكابتن إنه دفع لكم»; the 60-second countdown starts when a device opens the request (it rings until then), stops while the dispute sheet is open and the request never waits more than 3 minutes; «المبلغ صحيح — سُلّم الطلب»; «الطلب غير جاهز أو ناقص» splits into not ready yet and an item short.
- **Status:** a confirm on «حتى نعيد الفتح»; a new «حتى موعد الفتح القادم» and a heads-up 15 minutes before the scheduled close; «زحمة» replaces «وضع الضغط».
- **Device check:** a wizard on first activation (one screen per failing item), a checklist on re-runs; screenshots stay grey placeholders until real captures from five Arabic-UI phones (Samsung, Xiaomi, Huawei/Honor, Oppo/Realme, Vivo) that the owner arranges.
- **Words:** the restaurant app speaks to the team in the plural, the portal to one owner in the singular; live help is «العمليات» on both surfaces and «الدعم» is the tickets page; who answered is named by the device only; time units as part (a); 12-hour times with ص/م and ranges as «من … إلى …».
- **Money (portal):** «عليك / لك» in words, never signs; exceptions are «تعديلات على الحساب», each with its date, reason, who decided and its calculation; «حصتك من خصم العرض»; the issued statement apart from «هذا الأسبوع حتى الآن»; a «كيف أدفع» block; one exchange rate printed on each statement; a comparison with last week down to the total; «لدي استفسار» on every line with an open inquiry's badge; a disputed statement is paid as issued and corrected in the next one; a customer complaint charged to the restaurant is a statement line with its evidence, an objection deadline and a notification; commission is rounded per order to the nearest lira and the statement adds the lines; the late-receipt help line; the statement on a phone as summary, adjustments and day cards with the total fixed.
- **Cashier money:** «مقبوض اليوم من الكباتن» per currency, cash in hand only.
- **Portal board:** read-only, with a call to the restaurant's device or to operations on late cards; «أجهزة تستقبل: {العدد}» in the top bar; the no-receiving-device banner offers «إيقاف مؤقت».
- **Other:** a copy button on the pairing code; where to download the Windows app; the restaurant name dropped from the phone's top bar.

### Texts settled in part (b)

Written into RA Appendix B; texts still marked «proposed» on the frames stay proposed until their screen's slice.

### Follow-ups (part b)

Spec edits the owner approved here, applied with the screens they shape:

- RA §8.3, §8.5: the ring's «صنف غير متوفر» path (accept the rest, operations call the customer); the guard after an accept; the next order after one second.
- RA §8.8, R7: one-time «+5 · +10 دقائق»; «الطلب جاهز» with a 5-second undo; «جاهز» disabled while an item report is open.
- RA §8.10, AP and the captain app: the pickup countdown from the moment a device opens the request, paused while disputing, at most 3 minutes; the new labels and the two reasons for not handing over.
- RA §7.2: a confirm on the open-ended pause, «حتى موعد الفتح القادم», the 15-minute heads-up, the auto-pause's own text; «زحمة».
- RA §12, AP §8.7, §13.5: words instead of signs; adjustments with date, calculation and statement; the customer-complaint line (F15) with evidence, deadline and push; pay as issued, corrected next week; per-order rounding to the nearest lira; one exchange rate per statement; the cashier's cash-in-hand total (an exception to the cashier's no-money rule).
- RA §5, §14: device names in conflict notices; the Windows download step; the sign-out and «فصل الجهاز» confirms.
- RA §17, portal: «العمليات» for live help, the device count in the top bar, calls on late cards, the no-device banner's pause.
- `/spec` first: whether orders that arrive while a restaurant is offline count toward the three unanswered orders; the office address and hours in Content and a «اطلب زيارة موظف» request; special opening hours (Eid, Ramadan).
- Phase 8: the portal's paused, locked and auto-paused states; a per-order inquiry on the phone statement; the full menu tools; result cards that stay until closed when they concern money or cancellation.

## Part (c): captain app

File: [04 Wireframes — C · Captain](https://www.figma.com/design/mEfPgvnDdlqjqGO2bWQUoK), same method and helper library as parts (a) and (b), with a captain library (map with the route, the step sheet, the slide control). 157 frames at 360 × 800 (owner, 2026-12-03: the order journey with every state and fail point, one frame per repeated pattern); the phone and code steps are part (a)'s SI frames. Sample order #4821: items 400 ₺, fee 40, discount −32; the customer pays 408 ₺ (12 $ at 1 $ = 34 ₺); the captain pays the restaurant 400, hands in 8 and earns 34 (22 base, 7 distance, 5 peak), paid on Thursday. One reference shift feeds every number (persona round): today Tuesday 08/12, custody 24 ₺ and 54 ₺ earned before #4821; after it the customer's 10 $ + 100 ₺ with 32 ₺ change leave «سلّم للمكتب 10 $ · واستلم من المكتب 308 ₺» (net 32 ₺) and 88 ₺ from three orders.

| Page                                | Frames                                                                                                                                                                                                                                                                           |
| ----------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| CA 01 Sign-in and joining           | Entry with «ماذا تحتاج», three refusals, session ended, application steps, document capture, status (review, interview, rejected), personal step, terms and review, sent, tour with the money page, cash setup (18)                                                              |
| CA 02 Device check, permissions     | Checklist, a failing step, test offer, result, location rationale, full-screen alerts refused, the daily ring test (7)                                                                                                                                                           |
| CA 03 Home and availability         | Offline, online with peak, no offers with the reason, busy with the order card, no internet, loading, blocks, max pickup, hand-in, three unanswered, grace, suspended, banners, location, the order bar, low acceptance, blocked morning, after the hand-in, after an order (19) |
| CA 04 Offer                         | Map with the route and slide to accept, assigned above my maximum, handover, missing values, last seconds, sending, reject with undo, expired, gone, locked Android and iPhone (11)                                                                                              |
| CA 05 to CA 08 Active order         | Step 1 (9), step 2 and the pickup request with its three waiting states, the dispute sheet and the restaurant's change (15), step 3 with late and moved-pin states (10), the door with pings and the confirm (7)                                                                 |
| CA 09 Payment at the door           | Start, what the customer gave, paid in full, mixed currencies with change, short with the reason, paid more with the tip, amount changed, currency refused, offline, collect after an operations outcome (10)                                                                    |
| CA 10 Order end                     | Summary per currency, pay not computed, cancelled before and after paying, withdrawn, failed, handed over, charge, the pending card on Home, summary paid in lira (10)                                                                                                           |
| CA 11 Problems, handover, emergency | «مشكلة», can't complete, waiting for operations, searching, no captain found, handover giving and receiving with the code, emergency hold, sent, no location, platform stop, test order, «هل أنت مصاب؟» (13)                                                                     |
| CA 12 Money                         | Earnings, an order's calculation, a negative week, statements, statement, custody per currency, entries and receipts, desk count difference, overdue, settled morning and evening, the office hand-in guide (morning and evening), empty (14)                                    |
| CA 13 More, CA 14 Gates             | Performance, appeal with a voice note, history, profile and pay table, documents, settings during an order, support, messages; starting offline, update, maintenance with and without an order, new terms, the ongoing notification (14)                                         |
| P Prototype flows                   | C1 joining to activation, C2 blocked to settled, C3 offer to delivery, C4 pickup amount refused, C5 customer not answering, C6 handover, C7 end of shift                                                                                                                         |
| Size checks                         | 10 key screens at 360 × 640 and 393 × 873                                                                                                                                                                                                                                        |

### Evaluation (part c)

Three fresh evaluators, as in parts (a) and (b): heuristics (35 findings, one severity 4, nine 3), a cognitive walkthrough of seven tasks as the captain persona (23, one 4, ten 3) and Arabic, right to left and fail points (31, seven 3). After merging, 14 problems were severity 3 or 4, all fixed before the owner's review:

| Problem                                                                            | Fix                                                                                                             |
| ---------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| Custody said «عليك 32 ₺» when the captain must hand in 10 $ and get 308 ₺ back (4) | The action per currency is the headline everywhere («سلّم للمكتب 10 $ · واستلم من المكتب 308 ₺»), the net small |
| «لك» on custody lines read like earnings                                           | «زاد ما عليك / نقص ما عليك» in custody; «لك / عليك» kept for money paid to the captain                          |
| «متصل» meant the state, going online, a call and the network                       | «متصل» is the state only; «ابدأ العمل / أوقف العمل», «لا يوجد إنترنت», «ساعات العمل»                            |
| The switch caption read as the state; «متصل متاح» beside «لا تصلك عروض»            | A verb caption; the big word becomes «لا تصلك عروض» while blocked                                               |
| The currency sign and percentages moving inside sentences                          | Every amount and percentage is its own left-to-right run                                                        |
| Paying the restaurant in two currencies hidden behind a link                       | «دفعت بأكثر من عملة», the remainder filled in, the waiting screen echoing the lines sent                        |
| The restaurant amount hidden while checking items                                  | «ستدفع للمطعم 400 ₺ بعد تأكيد الأصناف»                                                                          |
| No progress toward «الزبون لا يستجيب»                                              | «الوقت 6 من 15 دقيقة · التنبيهات 2 من 3»                                                                        |
| A breakdown was last in «مشكلة», «حادث أو طارئ» led nowhere                        | «لا أستطيع إكمال الطلب (عطل، حادث…)» first; «خطر عليّ الآن ← طوارئ»                                             |
| No outcome when no captain is found for a handover                                 | A frame where operations decide: wait, or return the food                                                       |
| No «طوارئ» on the payment screens                                                  | The hold button in their top bar                                                                                |
| Who bears a shortfall; two refund paths after a cancellation                       | Owner decisions below                                                                                           |
| The Syrian pound offered as an equivalent, then refused                            | Only the currencies the order accepts                                                                           |
| «قبول» on the lock-screen notification accepted blind                              | The notification opens the offer                                                                                |

Fail points: F2, F5 to F10, F12, F15, F16 adequate; F3/F4, F11, F13, F14 partial, closed by the owner's decisions below; F1 (another file) and F17 correctly absent. Prototype: 65 frames, 61 links, 7 flows with branches, audit clean; C3 run in the browser from the offer to the summary, C6 to the handover.

### Persona review (part c)

Asked by the owner after the page-by-page approval: judge everything as a captain, by professional quality rather than by the spec. Two captain personas walked every frame (Omar, an experienced full-time captain, 49 findings; Abu Ahmad, a new captain who reads slowly, 78) and all seven flows were run in the browser (35). The main problems: sample numbers that disagreed between frames (the same debt as 24, 86 and 118 ₺; #4821's pay against the pay table), three main buttons dead in the prototype, the money model never explained to a new captain, five names for the captain's state, custody still a single lira total on Home, no injury question after an accident, and missing screens (the office hand-in, the application's first and last steps). Everything of severity 2 to 4 was fixed; a second run of all flows found 23 more (wrong morning office amounts, branches ending on the wrong summary, story contradictions), all fixed, and C2 was run again end to end.

Added frames: the application's personal step, terms and review, and sent confirmation; a tour page on how the money works; Home blocked in the morning, online after the hand-in, and after order #4821; the office hand-in guide (morning and evening); a settled evening state with both receipts; «هل أنت مصاب؟» after an accident; a summary paid in lira.

### Owner decisions (2026-12-03 and 2026-12-04)

- **Order screen:** full map with a draggable step sheet (D1); every step confirmed by sliding toward the end side, with press-and-hold on the knob as the non-drag alternative (WCAG 2.5.7); «مشكلة» in the top card, «طوارئ» held 2 seconds on the map.
- **Offer:** full map with the route, me → 1 the restaurant → 2 the customer's neighbourhood (no exact pin before pickup); the pay largest; «اسحب للقبول»; «رفض» small at the top with a 3-second «تراجع»; the lock-screen notification only opens the offer.
- **Pickup:** three waiting states (the restaurant has not opened the request; 60 seconds of review; disputing, countdown stopped); the restaurant's change recorded like the door change; a lasting line «أكّد المطعم استلام 400 ₺» or «اعتُبر المبلغ صحيحاً — لم يردّ المطعم» with a chime; with weak GPS, «اطلب من المطعم تأكيد وصولي» rings the restaurant's device.
- **On the way and at the door:** past the promised time, a quiet line and «اتصل بالزبون»; the customer moves the pin on request and the route redraws (operations review the distance); «الزبون لا يستجيب» needs a short confirm; operations waits show the elapsed time and «إن لم يردّوا خلال 5 دقائق اتصل بهم».
- **Door money:** the amount due in the customer's currency first, «قبضت 408 ₺ كاملاً» in one tap, otherwise big currency choices then one field per currency with the change proposed; a shortfall goes on the captain's custody until operations review it; «تركه لي إكرامية» records the change as returned.
- **Order end:** what the captain paid a restaurant for a cancelled order is always repaid at the office; a captain who followed the no-answer steps gets the full order pay; a card with money or an instruction stays on Home until it is settled.
- **Handover:** the giving captain sees the receiver's photo and plate and reads a 4-digit code the receiver types.
- **Money:** the portal's patterns (words, a line per currency, each order's calculation, «لدي استفسار», last week's comparison); captain pay rounded per order to the nearest lira; a settled custody state with the day's receipt.
- **Home and setup:** the state card, then custody, then today; acceptance below 70 % as a line inside «اليوم»; a 3-second ring test on the first «ابدأ العمل» each day; «تحتاج: هوية، إخراج قيد، «لا حكم عليه»، مركبة مرخّصة، وعمرك 18 سنة أو أكثر» under «انضم ككابتن»; a voice note instead of typing on appeals and reports.

- **Persona round (2026-12-04):** the captain's state is «في العمل / خارج العمل / في طلب», with «ابدأ العمل / أوقف العمل»; «متصل» only for the internet. «عهدتي» stays, with «نقود الزبائن التي معك، تسلّمها للمكتب كل يوم»; «العُدّة» becomes «المعدّات»; live help stays «العمليات». The offer says «أجرك (يُصرف الخميس)», «يبقى معك 8 ₺ للشركة، تسلّمها للمكتب» and the total distance and time. A customer missing at the address after the restaurant was paid: full pay; a cancellation after reaching the restaurant: the base pay (22 ₺), before: nothing; no waiting pay at the customer's door; the driving licence stays optional. Days the office is closed do not count: Thursday's cash is due on the next opening day, and the captain works on Friday under the limit. The custody limit counts the net at today's rate while screens show each currency. «تعرّضت لسرقة» opens the emergency path and freezes custody until operations review; «حادث» first asks «هل أنت مصاب؟». Problem reasons follow the step; a pickup dispute offers two choices of equal weight with «لن يُخصم منك شيء حتى تراجع العمليات»; a charge can be objected to within 3 days.

### Rules for the build (part c)

- The step slide and «اسحب للقبول» take a press-and-hold of the knob too; the knob starts on the start side and moves toward the end side.
- A sheet over the map caps at 60 % of the height and scrolls inside, the slide stays pinned and the top card folds to one line: at 360 × 640 step 2 took 85 %, the door 79 %, the offer 64 %.
- Custody is never one converted total when more than one currency is held: one line per currency, the net small.
- The order screen shows only banners B1, B2 and B9; the offline banner on an order says the steps are kept and sent.

### Texts settled in part (c)

Written into CA Appendix B; texts still marked «proposed» on the frames stay proposed until their screen's slice.

### Follow-ups (part c)

Spec edits the owner approved here, applied with the screens they shape:

- CA §8.2, §8.3, §4.4: the offer's map and route, «اسحب للقبول», «رفض» with undo, the notification opening the offer.
- CA §9.1–9.6: the slide with hold, the three pickup waiting states, the restaurant's change, the pickup result line, the late line, the confirm on «الزبون لا يستجيب», operations waits with the elapsed time and fallback.
- CA §9.2 with RA and the server: «اطلب من المطعم تأكيد وصولي» on the restaurant's device.
- CA §9.7, App. C: the currency choices first, the shortfall on custody until reviewed, «تركه لي إكرامية».
- CA §9.10–9.12, AP §10: the office always repays a cancelled pickup; full pay on a no-answer failure that followed the steps; the pending card on Home; the handover's photo, plate and 4-digit code (server).
- CA §10.2–10.6, AP §13.5: custody per currency as the headline; «زاد / نقص ما عليك»; captain pay rounded per order to the nearest lira; the settled state.
- CA §4.5: the daily 3-second ring test; CA §5.1 the requirements line; CA §11.1 the acceptance line in «اليوم»; CA §11.3 and §13 voice notes (server storage).
- Persona round: CA §5.2 (personal step, terms and review shown together, sent confirmation), §5.5 (the money tour page), §7.1–§7.5 and AP (state words, the closed-day rule, the custody explanation), §9.10–§9.12 and AP §10 (pay on a missing customer and on a cancellation after reaching the restaurant), §9.11 (step-aware reasons, robbery with frozen custody, the injury question, the ambulance call), §10.2–§10.3 (the office hand-in guide, the settled state), §12.3–§12.4 («المعدّات»), CA Appendix B and C.
- `/spec` first: the customer moving the pin during delivery (CU, CA, server; with D6 and F14); the change rule at the door stays with part (a)'s F13 `/spec`.
- Phase 8: the restaurant's device-check screenshots apply here too (five Arabic-UI phones); the sample data checked end to end before user tests.

## Part (d): admin panel

File: [04 Wireframes — D · Admin panel](https://www.figma.com/design/rvqjCNNv4svWtGGSQbtCDq), same method and helper library as parts (a) to (c), with an admin library (shell with sidebar or rail, top bar, alert card and tray, board, order panel, next-step box, money preview per party, dialog footer, phone shell). 114 frames: web at 1440 × 900, the phone at 360 × 800. One reference shift feeds every number: Tuesday 08/12 about 1:31 م, dispatcher حسن (OPS and FIN), order #4821 from مطعم بيت الشاورما to أحمد (items 400 ₺, fee 40, discount −32, total 408 ₺), captain عمر with 24 ₺ owed before the order; after it he hands in 10 $ and gets 308 ₺ back, so his custody returns to 0 (the 32 ₺ he owed after the order is the net of that settlement), as in part (c).

| Page                                   | Frames                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| -------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| AD 01 Access and frame                 | Sign-in, the authenticator code, refused or locked, first-time QR and backup codes, the sound gate, the idle warning, the permission page, my sessions (9)                                                                                                                                                                                                                                                                                                                                                                                             |
| AD 02 Dashboard and alerts             | Dashboard at shift start with the «بداية ورديتك» block, the critical tray on any page, the alerts page and today's history, the emergency stop dialog, approvals, the desktop notification (7)                                                                                                                                                                                                                                                                                                                                                         |
| AD 03 Operations room                  | Three zones (queue, board, panel), the panel open with the board as a compact list and the sidebar as a rail, a filter, quiet night, connection lost, emergency stop running, escalation to the owner by WhatsApp, the command palette (8)                                                                                                                                                                                                                                                                                                             |
| AD 04 Order journey #4821              | Restaurant not answering, call, accept and reject on its behalf; no captain, the picker, offer sent, nobody online, assigned; late prep, item ran out, edit and its wait, captain waiting; pickup dispute, confirm on behalf, the money dialog's L, X and K; GPS lost, handover, emergency, withdraw, late delivery; the door, outcome, shortfall, record delivery; cancel, compensation over the cap, finished read-only, change outcome, SUP and FIN views, the «إجراءات» menu (37)                                                                  |
| AD 05 Map, history, customers, tickets | Live map with a captain card, map failed as lists, history with export, a customer blocked for dues, the block dialog, tickets with SLA words, a pickup-dispute ticket resolved by FIN (7)                                                                                                                                                                                                                                                                                                                                                             |
| AM 01 Admin patterns                   | List, quick drawer, profile tabs, pause dialog, wizard, activation checklist, menu editor, change request before and after, the captain hiring board, offboarding, a config card with its calculator, a pay table's pending version, page banners, the audit log (14)                                                                                                                                                                                                                                                                                  |
| AM 02 Money and cash desk              | Desk with no session, opening float, the desk, Omar's hand-in, its preview and the 80 mm receipt, a hand-in with a difference, a critical alert mid-count, the blind close in two steps, sessions, Thursday pay, Saturday statements, exchange rate, manual entry (15)                                                                                                                                                                                                                                                                                 |
| PH Admin on the phone                  | Alerts, the room as tabs with late first, the order full screen, the call sheet, «افتح على الحاسوب», «المزيد» with «الصندوق», a field session, Saturday statements, the field settlement, offline, the map, two checks at 360 × 640 (13)                                                                                                                                                                                                                                                                                                               |
| SZ Size checks                         | The room with the panel, the desk and the dashboard at 1366 × 768; the room with the rail at 1024 × 768 (4)                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| P Prototype flows                      | 14 standalone flows, each ending on a result screen: F1 shift start to an assigned captain, F2 restaurant not answering to accepted on its behalf, F3 item ran out to the restaurant's confirmation, F4 no answer at the door to «وهمي» sent to the owner, F4b the shortfall resolved, F4c the delivery recorded for the captain, F5 the desk hand-in to the receipt, F5b a hand-in with a difference, F5c an alert mid-count, F6 the blind close in three steps, F7 the Saturday field visit, F8 reconnect, F8b the phone retry, F8c the idle warning |

### Evaluation (part d)

Three fresh evaluators: heuristics (24 findings, none severity 4, eight 3), a cognitive walkthrough of eight tasks as the dispatcher, the owner and finance (about 45, seven 3) and the fail points with Arabic, right to left and arithmetic (one 4, three 3). After merging, 17 problems were severity 3 or 4, all fixed:

| Problem                                                                                | Fix                                                                                                                  |
| -------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------- |
| Omar's custody shown as 54 then 454 ₺, backwards to the hand-in (4)                    | One story: 24 ₺ owed before, «له 376 ₺» after paying the restaurant, «يسلّم 10 $ · يستلم 308 ₺» at the desk          |
| The desk showed the drawer's totals, defeating the blind close                         | The desk shows counts only; each captain's row says the hand-in per currency in words                                |
| Hand-in fields prefilled with the expected amounts and «مطابق» before any input        | Empty fields, the difference only after typing, a tick for the cash paid out                                         |
| No hand-in with a difference (F16)                                                     | A frame: «ناقص 1 $», a reason, the captain agrees or objects, kept on custody until finance reviews                  |
| An alert mid-count changed the form and had no acknowledge                             | The form stays as typed, «معاملة غير مكتملة» on the session line, «استلمته» on the tray                              |
| Desktop alert cards had no acknowledge without acting                                  | «استلمته» on every unheld alert card and tray card, as on the phone                                                  |
| Reasons, outcomes and the responsible party preselected in money and blocking dialogs  | Nothing preselected; the confirm stays disabled until chosen («يُفعَّل بعد اختيار السبب»)                            |
| Dialogs hid a new critical behind the overlay                                          | A «حرج جديد» strip inside the dialog with «فتح (يبقى اختيارك هنا)»                                                   |
| The 1024 room lost the queue's header and two of three cards                           | The queue keeps its header, count and every card                                                                     |
| With the panel open the active filter disappeared                                      | A filter line on top of the compact list                                                                             |
| Timers in several unlabelled forms                                                     | One rule: card = time in the column, queue = time to the limit, clock times with «ص/م»; «تجاوز 8 د» on the phone too |
| Idle sign-out while only watching the room                                             | No idle sign-out while the room or alerts page is open with the sound on; the 12 h limit stays (owner, H01)          |
| Masked phone numbers rendered reversed                                                 | Every phone number is a left-to-right run of its parts                                                               |
| The phone field settlement had a fixed amount, no second currency, no partial payment  | One editable field per currency, partial allowed, «مراجعة القبض»; the field session opens at 0                       |
| No phone path to the restaurant to settle                                              | A phone list of Saturday statements, overdue first, from «الصندوق» and from the overdue alert                        |
| The pickup-dispute ticket had no claim, history or order link, drawn as the dispatcher | Drawn as لمى (FIN): «استلمتها», status, the order link, the timeline, editable lines with the rate and its age       |
| The block dialog's reasons differed from App. B                                        | App. B «Customer block» list                                                                                         |

Fail points: F3 to F12 adequate; F13, F15 to F17 partial (the change code at the door stays with part (a)'s `/spec`; free re-delivery, overdue +2 days and the restaurant's three-strike pause drawn later with their slices); F1 correctly absent; F2 (lost demand) and F14 (delivery away from the address) have no admin frame yet, listed below. Prototype: 8 flows, 31 links, audit clean; F1 run in the browser to the offer, F7 from «المزيد» to the field settlement.

### Owner review (2026-12-04)

The owner approved every page in order, each shown as a screenshot with its open questions; fixed during the review: the sign-in cards centred at 440 wide, the permission card at the top, the emergency stop dialog with its reason chosen, the open order panel (room and 1366 check) showing its sections under «الخطوة التالية», 64 alert-card button rows that clipped «قبول نيابة» (six now wrap to two lines), the ticket filters above the table. Decisions:

- **Idle sign-out (H01):** none while the room or alerts page is open with the sound on; the 12-hour session limit stays (OD-2 and AP §5 change).
- **Emergency stop:** the dialog is the protection; no hold or typed confirmation.
- **Opening an order in the room:** the board becomes the compact list.
- **Captain picker:** «إرسال عرض رغم ذلك» only when the pickup amount is the blocker; busy captains and those over the custody limit stay disabled.
- **Live map at scale:** a pin shows the name and a state icon; the words show on hover and in the captain card.
- **Settings changes:** the owner saves directly with the preview, the effective date and the audit log; no second approval in V1.
- **Drawer close:** «إعادة العدّ» once; both counts stay in the audit log.
- **Money on the phone:** stays on the computer, except the field session and the Saturday settlement.

### Persona review (part d)

Asked by the owner after the page-by-page approval: judge every page and flow as the owner, by professional quality rather than by the spec. Two owner personas walked every frame (money and the cash desk, 38 findings; live operations, 46) and all flows were run in the browser (40). The main problems: the prototype's dialog buttons were not linked (the only live area sat behind the dialog), four flows ended in a dead end or on the wrong order, the #4830 frames showed #4821's customer and restaurant, «له / عليه» used for custody where the owner reads a debt, no step for the float kept for tomorrow at the drawer's close, timers written as clock-like «6:40», reason chips not selected while the confirm looked active, a pickup dispute that cost the captain 40 ₺ before finance decided, a «وهمي» outcome that let a captain keep the food and his money with no check, and no view of the captains in the operations room. Everything of severity 3 and 4 and every severity 2 problem of wording, numbers or links was fixed; five severity 2 layout items wait for their slices (Follow-ups). A second run of all 14 flows: every flow finishes by its natural button (no severity 4); 27 findings, six of severity 3 (a dialog's close that recorded the delivery, F3's money not updated after the edit, the shortfall custody line, result screens that kept the starting state, a toast naming the wrong captain, the phone result contradicting itself), all fixed with the severity 2 wording and number fixes. Left for the prototype of each slice: prefilled count fields, an updated room after a flow's last close, and F5b reusing the hand-in preview. The pickup-dispute decision stays with finance («حتى تقرر المالية»), as the money persona asked.

Changes:

- **Words:** the captain's cash hand-in at the office is «توريد» everywhere («بانتظار التوريد», «تأكيد التوريد», «توريد اختياري» under the limit); custody in previews reads «عليه / وله» after the order, and the hand-in preview says «يسلّم / يستلم» without tags; durations are «منذ 2 د» and «منذ 40 ث», clock times keep «ص / م»; «طلبان», «طلب واحد», «منذ دقيقتين»; the alert count is «حرجة بلا استلام: 3» and the hour's load «تنبيهات هذه الساعة 7 · الحد 12».
- **Drawer close:** a third step «ما يبقى للغد» (the float kept, the rest handed to the owner with a receipt), the steps «من 3».
- **Dialogs:** a handover moves only the food, the first captain keeps «له 400 ₺» repaid at the hand-in, with a call-based fallback when the code cannot be read; a pickup dispute has no prefilled amount and the difference stays pending for the captain until finance decides («الخلاف على 40 ₺ ما زال مفتوحاً»); recording a delivery needs the captain and the customer on the phone; «وهمي» on a customer with earlier orders goes to the owner for approval; «المطعم مغلق» pauses the restaurant until it reopens (no separate tick); accepting on the restaurant's behalf records who confirmed by phone; «+10 دقيقة» is the default delay; «إلغاء الطلب» sits apart at the end of «إجراءات»; the robbery next step cancels and freezes custody instead of a handover.
- **Room and dashboard:** a «الكباتن الآن» card under the queue (available, busy, blocked, offline, the nearest); the queue badge 0 when nothing needs you; no «إيقاف طارئ» badge on every card while the banner shows it; the picker filter «إخفاء غير المؤهَّلين» off by default and limits in the base-currency equivalent («2,190 ₺ مكافئ من 1,500 ₺»); restaurants counted «من 25»; queue buttons dimmed while offline; the idle warning counts «دقيقة و42 ثانية».
- **Money pages:** net columns and balances say «عليه»; the Thursday total line with its approver; restaurant statement states «لم يسدّد / سدّد في زيارة / سدّد في المكتب»; the field receipt with two signatures; the pay version's start day and its tier words; finance tabs on the desk.
- **Prototype:** every dialog button, close and back linked; result screens with a success message for each flow's end; the flows split into 14 standalone scenarios (each with its own sample story).

### Owner decisions (2026-12-04)

- **Scope:** about 120 frames: the order #4821 journey with every state and dialog, alerts, the cash desk's day with Thursday and Saturday, one frame per admin pattern, the phone.
- **Operations room:** three zones: «يحتاجك الآن» at the start (alerts and unassigned orders ranked by time left), the board of five columns in the centre, the order panel at the end; when the panel opens the sidebar becomes a rail and the board a compact list (AP §9.2 change).
- **Order detail:** one page in a side panel of about 560 to 640: a sticky header, «الخطوة التالية» with one button, sections in order with jump links, every other action in «إجراءات», disabled ones saying why.
- **Sizes:** 1440 × 900; the room, the panel and the desk checked at 1366 × 768 and the room at 1024 (rail); key phone screens at 360 × 800, checked at 360 × 640.
- **Escalation:** a critical not acknowledged in 3 minutes goes to the owner by WhatsApp from the code-sending number (`/spec`, server).
- **Keyboard:** Ctrl+K and a few shortcuts bound to key position, each beside a visible button.
- **Cash:** a blind count at the drawer's close only; a captain's hand-in keeps the expected amount visible (AP §9.10 change).
- **Money preview:** one card per party in words, «عرض القيود» for the entries, a button that names the act.
- **Texts:** a new [AP Appendix D](../product/v1/admin-panel/appendix-d-main-arabic-ui-texts.md); reason lists for actions without one added to App. B («سبب آخر» needs text).
- **Collection pending:** stays in «الكابتن وصل» with a badge.
- **Gaps:** the code-sender alert for OPS shows «اتصل بالمالك» and the sender state read-only; FIN can open AD-54; «الصندوق» sits in the phone's «المزيد» with the field settlement (AP §6 change).

### Rules for the build (part d)

- One modal at a time and never a modal for an alert; a dialog shows a «حرج جديد» strip and keeps what was typed.
- No reason, outcome or responsible party is preselected where money moves or someone is blocked; the confirm names the act and stays disabled until chosen.
- Custody and hand-ins are always per currency in words («يسلّم 10 $ · يستلم 308 ₺»); the drawer's total is never shown to the person who will close it.
- Phone numbers, amounts, percentages and times are separate left-to-right runs; maps are never mirrored; forward chevrons point to the end side.
- Below about 1200 the sidebar is a rail with labels on hover and focus; the queue never drops cards at any size.

### Texts settled in part (d)

Written into AP Appendix D and Appendix B; texts on the frames stay «proposed» until their screen's slice.

### Follow-ups (part d)

- AP §9.2 (three zones, compact list, rail), §9.3 (the order panel, the «حرج جديد» strip, no preselection), §9.10 (blind close only at the drawer's close, the hand-in with a difference, «معاملة غير مكتملة» blocking the close), §6 (FIN on AD-54, «الصندوق» on the phone, the code-sender alert for OPS), §7.3 («استلمته» on desktop cards), with the screens they shape.
- `/spec` first: the escalation to the owner by WhatsApp (server and AP §9.1); the idle rule while watching the room (owner decision H01; AP §5); the single recount at the drawer's close (AP §9.10).
- Missing frames for later slices: F2 lost demand on the dashboard, F14 the «تسليم بعيد عن العنوان» review, the restaurant's three-strike pause, the overdue statement after two days, free re-delivery.
- Sample data: AM-24/25 nets pay against custody; check with domain §8.5.5 before the money slices.
- From the persona review, drawn with their slices (severity 2, layout work rather than wording): the critical tray on the dashboard frames, the 1024 room keeping the queue on the start side with «استلمته» and its filter line, board cards with each order's own total, the emergency-stop dialog (one message field, a preview of the actual text, what restaurants and captains see), the waiting pay's amount; part (c)'s captain texts move to «توريد» for the cash hand-in.

## Sources

Accessed 2026-12-02.

- Fidelity, prototypes and content: [NN/g hi-lo fidelity](https://www.nngroup.com/articles/ux-prototype-hi-lo-fidelity/); [NN/g wireflows](https://www.nngroup.com/articles/wireflows/); [NN/g fake copy](https://www.nngroup.com/videos/fake-copy/); [NN/g empty states](https://www.nngroup.com/articles/empty-state-interface-design/); [NN/g skeleton screens](https://www.nngroup.com/articles/skeleton-screens/); [Android offline-first](https://developer.android.com/topic/architecture/data-layer/offline-first).
- Screen size and touch: [StatCounter, Syria screen resolutions](https://gs.statcounter.com/screen-resolution-stats/mobile/syrian-arab-republic); [StatCounter, Syria mobile OS](https://gs.statcounter.com/os-market-share/mobile/syrian-arab-republic); [Android window size classes](https://developer.android.com/develop/ui/compose/layouts/adaptive/use-window-size-classes); [NN/g touch targets](https://www.nngroup.com/articles/touch-target-size/).
- Right to left and tools: [Material bidirectionality](https://m2.material.io/go/design-bidirectionality); [Android auto-mirrored icons](https://developer.android.com/reference/kotlin/androidx/compose/material/icons/Icons.AutoMirrored); [Figma right-to-left text](https://help.figma.com/hc/en-us/articles/4972283635863); [Figma prototypes on mobile](https://help.figma.com/hc/en-us/articles/360040321093).
- Evaluation and testing: [NN/g ten heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/); [NN/g severity ratings](https://www.nngroup.com/articles/how-to-rate-the-severity-of-usability-problems/); [NN/g heuristic evaluation](https://www.nngroup.com/articles/how-to-conduct-a-heuristic-evaluation/); [NN/g cognitive walkthroughs](https://www.nngroup.com/articles/cognitive-walkthroughs/); [NN/g lower-literacy users](https://www.nngroup.com/articles/writing-for-lower-literacy-users/); [NN/g five users](https://www.nngroup.com/articles/5-test-users-qual-quant/); [NN/g moderated remote tests](https://www.nngroup.com/articles/moderated-remote-usability-test/).
- Delivery apps: [Baymard food delivery](https://baymard.com/blog/food-delivery-takeout-launch); [Zomato on Android](https://developer.android.com/stories/apps/zomato?hl=en).
- The owner's reference concept (Dribbble, 2025–2026): structure only, kept outside the repository.

Part (b), accessed 2026-12-03:

- Restaurant order apps: [Uber Eats Orders app](https://merchants.ubereats.com/gb/en/resources/learning-center/uber-eats-orders-app/); [DoorDash tablet overview](https://help.doordash.com/en-us/merchants/article/tablet-order-manager-overview); [Deliveroo busy mode](https://help.deliveroo.com/en/articles/2408618-how-to-give-yourself-more-time-to-prepare-food-with-busy-mode); [Deliveroo order ready and more time](https://help.deliveroo.com/en/articles/7048177-faqs-order-ready-need-more-time-buttons); [Wolt managing orders](https://merchant.wolt.com/en/aze/learning-center/manage-wolt-orders); [ShopeeFood pause orders](https://help.shopee.com.my/4/article/78512-%5BShopeeFood-Merchant%5D-How-to-Manage-Store-Opening-and-Pause-Orders); [Square KDS](https://squareup.com/help/us/en/article/7944-get-started-with-square-kds-android).
- Alerts on Android: [full-screen intent limits](https://source.android.com/docs/core/permissions/fsi-limits); [Play full-screen intent policy](https://support.google.com/googleplay/android-developer/answer/13392821); [notification channels](https://developer.android.com/training/notify-user/channels); [FCM message priority](https://firebase.google.com/docs/cloud-messaging/android-message-priority); [Don't kill my app, Xiaomi](https://dontkillmyapp.com/xiaomi); [Deliveroo tablet notifications](https://help.deliveroo.com/en/articles/1963114-setting-up-tablet-notifications).
- Sizes: [Android window size classes](https://developer.android.com/develop/adaptive-apps/guides/use-window-size-classes); [StatCounter tablet resolutions](https://gs.statcounter.com/screen-resolution-stats/tablet/worldwide); [StatCounter desktop resolutions](https://gs.statcounter.com/screen-resolution-stats/desktop/worldwide/).
- Owner money pages: [DoorDash payouts and statements](https://merchants.doordash.com/en-us/learning-center/payout-and-monthly-statement); [Uber Eats earnings and invoices](https://merchants.ubereats.com/pl/en/resources/learning-center/earnings-and-invoices); [Deliveroo invoices](https://help.deliveroo.com/en/articles/2037435-invoices-and-payments); [NN/g mobile tables](https://www.nngroup.com/articles/mobile-tables/); [NN/g dashboards](https://www.nngroup.com/articles/dashboards-preattentive/); [NN/g icon usability](https://www.nngroup.com/articles/icon-usability/).

Part (c), accessed 2026-12-03:

- Offers and acceptance: [DoorDash accepting an order](https://help.doordash.com/dashers/s/article/How-to-Accept-an-Order?language=en_US); [Wolt partner app](https://explore.wolt.com/en/cze/couriers/learning-center/partner-app); [Bolt accepting orders](https://bolt.eu/support/articles/4402073680530/); [Deliveroo accepting orders](https://rider.deliveroo.co.uk/support/orders/accepting-orders); [Uber delivery](https://www.uber.com/us/es/drive/delivery/); [algorithmic management, CHI 2015](https://minlee.ischool.utexas.edu/materials/Publication/2015-CHI_algorithmic_management.pdf).
- Glance, touch and confirmation: [US DOT distraction guidelines](https://www.transportation.gov/briefing-room/us-dot-releases-guidelines-minimize-vehicle-distractions); [Android touch targets](https://support.google.com/accessibility/android/answer/7101858); [Baymard accidental taps](https://baymard.com/blog/handling-accidental-taps-on-touch-devices); [WCAG 2.5.7 dragging movements](https://www.w3.org/WAI/WCAG22/Understanding/dragging-movements); [NN/g confirmation dialogs](https://www.nngroup.com/articles/confirmation-dialog/).
- Phones, sun and networks: [Android Go](https://developer.android.com/guide/topics/androidgo); [NN/g dark mode](https://www.nngroup.com/articles/dark-mode/); [Android offline-first](https://developer.android.com/topic/architecture/data-layer/offline-first); [full-screen intent limits](https://source.android.com/docs/core/permissions/fsi-limits).
- Cash and the door: [Uber cash trips](https://www.uber.com/tw/en/deliver/basics/making-deliveries/cash-trips/); [GrabFood cash orders](https://www.grab.com/my/zh/blog/driver/cash-orders-for-grabfood/); [DoorDash customer unavailable](https://help.doordash.com/en-us/dashers/article/how-to-complete-a-delivery-when-the-customer-is-unavailable); [Uber proof of delivery](https://developer.uber.com/docs/deliveries/guides/proof-of-delivery).
- Low literacy and safety: [Medhi et al., text-free UIs](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/02/ToCHI2711_Medhi.pdf); [Uber emergency button](https://www.uber.com/us/en/newsroom/emergencybutton/).

Part (d), accessed 2026-12-04:

- Alarm handling and operator screens: [ISA, from alarm floods](https://www.isa.org/intech-home/2021/august-2021/features/from-alarm-floods-to-highly-protected-status); [IChemE alarm management guide](https://www.icheme.org/media/16019/icheme-alarm-management-practical-guide-06_05_2021.pdf); [ABB alarm rationalization](https://new.abb.com/control-systems/system-800xa/800xa-dcs/operator-interfaces-hmi/alarm-management/article/alarm-rationalization); [APSF medical alarms](https://www.apsf.org/wp-content/uploads/newsletters/2023/3802/APSF3802-2023-6-a07-medical-alarms.pdf).
- Layout and keyboard: [Apple split views](https://developer.apple.com/design/human-interface-guidelines/split-views); [Retool command palette](https://retool.com/blog/designing-the-command-palette); [Superhuman command palette](https://blog.superhuman.com/how-to-build-a-remarkable-command-palette/); [hidden versus disabled](https://smashingmagazine.com/2024/05/hidden-vs-disabled-ux/); [W3C sortable table](https://www.w3.org/WAI/ARIA/apg/patterns/table/examples/sortable-table/).
- Stale data and offline: [Atlassian sync indicators](https://www.atlassian.com/engineering/sync-indicators); [Google offline sync guideline](https://developers.google.com/open-health-stack/design/offline-sync-guideline); [OWASP session management](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html).
- Cash drawers: [Oracle Xstore till reconciliation](https://docs.oracle.com/en/industries/retail/retail-xstore-point-of-service/24.0/rpxmo/reconcile-register-till.htm); [WCPOS reconciliation](https://docs.wcpos.com/pos/reconciliation).
- Right to left: [W3C inline bidi markup](https://www.w3.org/International/articles/inline-bidi-markup/); [Cloudscape bidirectionality](https://cloudscape.design/foundation/core-principles/bidirectionality/); [Wikimedia Codex bidirectionality](https://doc.wikimedia.org/codex/main/style-guide/bidirectionality.html).
