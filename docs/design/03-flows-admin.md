# Phase 3: Admin panel flows

Approved by the owner on 2026-12-02. Shared rules in [`03-flows.md`](03-flows.md); sources at the end. Surface `apps/admin`. **AD**: frame, whole-panel navigation and operations; **AM**: management modules 5, 6, 9–16 and dialogs AM-D01…D41. Persona: Hassan, one dispatcher with OPS + FIN (AP D1), laptop + phone.

## Screen map

Status: built · differs · missing · built-only.

### Frame, dashboard, alerts (AD)

| ID         | Screen                                          | §       | Status         | Note                  |
| ---------- | ----------------------------------------------- | ------- | -------------- | --------------------- |
| AD-01      | Sign-in (login, password, code)                 | 5.1     | built          | one refusal text      |
| AD-02      | Setup: a start, b QR, c password, d codes       | 5.1.3   | built          | also after TOTP reset |
| AD-03      | Frame: 03a top bar, b sidebar, c menu, d search | 7.1     | differs        | mode read-only        |
| AD-04      | Sound gate                                      | 7.3     | differs        | built full page       |
| AD-05      | Live bar                                        | 4.2     | missing        | silent polling        |
| AD-06      | Session warning                                 | 5.2     | missing        |                       |
| AD-07      | Permission page                                 | 6.1     | missing        | built: redirect       |
| AD-08, 09  | Not found · DATA home                           | —       | built-only     |                       |
| AD-10      | My sessions                                     | 5.2     | missing        |                       |
| AD-11      | Stop state in the top bar                       | 9.1.6   | differs        |                       |
| AD-12      | Critical tray under the top bar                 | 7.3     | missing        | bell count only       |
| AD-13      | Desktop notification                            | 7.3     | built          |                       |
| AD-14      | Global order panel `?order=`                    | 9.2.1   | differs        | board always behind   |
| AD-20, 20a | Dashboard · shift-start block                   | 9.1, 11 | built, missing | tiles poll 60 s       |
| AD-21, 21b | Emergency stop · running + resume               | 9.1.6   | built, differs |                       |
| AD-22, 22a | Alerts · alert card                             | 9.1.3   | built, differs | actions: open order   |
| AD-23      | Emergency sign-in code                          | 6.3     | built-only     |                       |
| AD-24      | Approvals (OWN)                                 | 6.4     | built          |                       |

### Operations room, order, map, history, customers, support (AD)

| ID            | Screen                                     | §        | Status           | Note                |
| ------------- | ------------------------------------------ | -------- | ---------------- | ------------------- |
| AD-30         | Operations board                           | 9.2      | differs          | badges, filters     |
| AD-31, a, b   | Order detail · next step · parties         | 9.3.1    | differs, missing | money, map          |
| AD-32…57      | Order dialogs (below)                      | 9.3.2    | built            | except below        |
| AD-37, 40, 51 | Delivery, arrival, pickup on behalf        | 9.3.2    | missing          | routes exist        |
| AD-46, 47     | Call · internal note                       | 5.4, 4.5 | missing          | no routes           |
| AD-53, 57     | Wait · disconnect                          | —        | built-only       |                     |
| AD-34         | Assign picker                              | 9.3.2    | differs          | accepted/ready only |
| AD-58         | Money-dialog pattern                       | 7.4      | differs          | no notified list    |
| AD-60         | Map; a captain, b restaurant, c unassigned | 9.4      | built            |                     |
| AD-61         | Order history + export                     | 9.5      | built            |                     |
| AD-62, 63     | Customers · profile                        | 9.8      | built, differs   | reveal, address map |
| AD-63a–l      | Profile dialogs (below)                    | 9.8      | built            | 63l missing         |
| AD-64         | Dues receipt                               | 9.8      | built            |                     |
| AD-65, 65a    | Tickets · manual ticket                    | 9.9.2    | built            |                     |
| AD-66, a, b   | Ticket · resolve · close unresolved        | 9.9.3    | built            | appeal built-only   |

Order dialogs (allowed in · who): AD-32 «قبول نيابة عن المطعم», AD-33 «رفض نيابة عن المطعم» (placed · OWN, OPS) · AD-34 assign (accepted/ready) · AD-35 «سحب وإعادة تعيين» (assigned, before pickup) · AD-36 «تسليم لكابتن آخر», AD-37 «تسجيل التسليم نيابة عن الكابتن», AD-38 «تحديد النتيجة» (picked_up/arrived) · AD-39 «تسجيل التحصيل نيابة عن الكابتن» (awaiting collection) · AD-40 «تسجيل وصول الكابتن» (assigned, not at_merchant) · AD-41 «تعديل الوقت» (accepted/ready/picked_up) · AD-42 «تعديل الطلب» (before / after pickup) · AD-43 «إلغاء الطلب» (placed/accepted/ready) · AD-44 «تغيير النتيجة» (finished ≤ 7 d · OWN) · AD-45 «تعويض الزبون» (any · OWN, OPS, SUP) · AD-46 «اتصال» · AD-47 note · AD-48 «فتح تذكرة» · AD-49 «إعادة إرسال الإشعار» (active) · AD-50 «توزيع يدوي لهذا الطلب» (unassigned, auto/mixed) · AD-51 «تأكيد الاستلام نيابة عن المطعم» (captain at restaurant) · AD-52 «إغلاق بلاغ صنف نفد» · AD-53 «انتظر» (report open) · AD-54 «حلّ النقص», AD-55 «تصحيح مالي» (finished · OWN, FIN) · AD-56 «تحرير الجهاز», AD-57 disconnect (captain online). AD-58 covers AD-35, 37–39, 42–45, 51, 54, 55.

Profile dialogs: a «حظر» · b «فك الحظر» · c «تسجيل دفع المستحق» · d «مسح المخالفات» / «إنهاء الإيقاف» · e «توثيق» / «إزالة الثقة» · f test account · g note · h «إغلاق الحساب» · i «تغيير الرقم» · j «تسجيل الخروج من كل الأجهزة» · k «فك حظر الجهاز» · l «تعويض».

### Shared AM patterns

- **AM-P1 list** (differs): one main action, filters in the URL (never a phone), sort, 50 rows + «عرض المزيد», export where the spec says, row → detail.
- **AM-P2 detail with tabs** `?tab=` (differs): header with state, figures and one main action by state. **AM-P2d** quick-view drawer (missing): 4–6 figures, main action, «فتح الملف».
- **AM-P3 confirm** (differs): effect, reason, money preview, notified list, outcome button (states, catalogue).
- **AM-P4 money** (differs): enter → «مراجعة» (server preview) → «تأكيد …» with an idempotency key → receipt.

### Management modules (AM)

| ID         | Screen                                               | §      | Status            | Note                 |
| ---------- | ---------------------------------------------------- | ------ | ----------------- | -------------------- |
| AM-01, 01d | Restaurants · quick view                             | 9.6.2  | differs, missing  |                      |
| AM-02…04   | Drafts · wizard · activation                         | 9.6.3  | built             |                      |
| AM-05      | Restaurant profile, tabs .1–.9                       | 9.6.4  | differs           | .7 link only         |
| AM-06, a–e | Menu; bulk price, availability, import, preview, log | 9.6.6  | built             | up/down              |
| AM-07, 08  | Change requests · request                            | 9.6.7  | built, differs    | no crop              |
| AM-10, 10d | Captains · quick view                                | 9.7.3  | differs, missing  |                      |
| AM-11      | Captain profile, tabs .1–.12                         | 9.7.4  | differs           | .6 missing           |
| AM-12…14   | Applications · review · offboarding                  | 9.7.1  | differs           | 14 built             |
| AM-15      | `/ratings`                                           | —      | built-only        | into AM-11.10        |
| AM-20      | Cash desk: drawer bar + 5 tabs                       | 9.10.3 | differs           | links today          |
| AM-21…23   | Hand-in; drawer 22a–c; sessions                      | 9.10.3 | built             |                      |
| AM-24…26   | Thursday · payout · statement                        | 8.5.5  | built             |                      |
| AM-27…29   | Restaurants · settle · statement                     | 8.7    | built, differs    | 28 phone layout      |
| AM-30…32   | Dues · deposits · receipt                            | 9.10.3 | built             | 30 on AD-63 only     |
| AM-33…38   | Balances, reports, rates, statements, entries        | 9.10   | built             |                      |
| AM-40…44   | Promo, report, banners, home, mass push              | 9.11   | built             | 43 up/down           |
| AM-50…52   | Cities · office · zones                              | 9.12   | differs           | no new city, pin     |
| AM-53…57   | Fees · pay · peak · defaults · dispatch              | 9.12   | built             | 56, 57 differ        |
| AM-60, 61  | Content .1–.7 · categories                           | 9.13   | built             |                      |
| AM-70…73   | Settings, apps, OTP, provider keys                   | 9.14   | differs           | 71 built, 73 missing |
| AM-80…85   | Team, caps, setup link, audit                        | 9.15   | built             |                      |
| AM-90, 91  | Reports · lost demand                                | 9.17   | built, built-only |                      |
| AM-95…98   | Export, crop, map field, banners                     | 7.4    | differs           | 98 missing           |

Tabs: AM-05 .1 overview · .2 status and account (built-only, kept) · .3 data, location, hours · .4 accounts, devices · .5 menu · .6 orders, ratings · .7 statement (embeds AM-37) · .8 contract · .9 notes, log. AM-11 .1 overview · .2 documents · .3 app · .4 vehicle · .5 contract · .6 kit, deposit · .7 custody, grace · .8 earnings · .9 orders, offers · .10 ratings, complaints · .11 violations · .12 notes, log. AM-60 .1 reasons · .2 FAQs · .3 work rules · .4 contact · .5 replies · .6 templates · .7 terms. AM-98 banners: no drawer session, not payday, stale rate, test mode, read-only, draft.

```mermaid
flowchart TB
  SI[AD-01] -->|first time| SU[AD-02] --> SI
  SI --> SG[AD-04 if recipient] --> F[AD-03 Frame]
  F --> DB[AD-20] & AL[AD-22] & BR[AD-30] & MP[AD-60] & HI[AD-61] & CU[AD-62] & TK[AD-65]
  F --> R[AM-01] --> AM05[AM-05] --> AM06[AM-06]
  F --> C[AM-10] --> AM11[AM-11] --> AM14[AM-14]
  F --> AP[AM-12] --> AM13[AM-13] --> AM11
  F --> FD[AM-20 Desk] --> T[[AM-21 · 24 · 27 · 30 · 31]]
  F --> CF[[AM-33…91]]
  AL & DB & BR & MP & HI & CU & TK & TR[AD-12] --> OD[AD-14 Order] --> ACT[[AD-32…57]]
```

## Navigation

- **Sidebar:** right side, 16 modules in AP §7.1 order, role-filtered, groups Live 1–4 · Parties 5–8 · Money 9 · Setup 10–13 · Control 14–16; icon + label rail under ~1200 px.
- **Top bar:** city · status · dispatch-mode switch with confirm (OWN, OPS) · search · bell «التنبيهات: {n}» · approvals (OWN) · user menu.
- **Pages:** list, detail with tabs, config (cards save alone), wizard; breadcrumb module › list › item › tab.
- **Order:** AD-14 panel over any page, which keeps its input; one modal dialog at a time. Drawers non-modal; AM-P4 previews in-page.
- **URL:** city, filters, tab, open order; never a phone, never a dialog.
- **Back:** closes the order panel, then pages; list restored; tabs and steps replace history; a dirty dialog asks «تجاهل ما أدخلته؟»; never re-submits from a receipt.
- **Desk under alert:** never navigates away; draft «معاملة غير مكتملة: {الكابتن}» in the drawer bar; the order opens beside.
- **Phone (§7.5):** bottom bar «التنبيهات» (start) · «الغرفة» · «الخريطة» · «المزيد»; full-screen detail. Simple actions: acknowledge, call, assign, accept on behalf, time, wait, resend, note, ticket. Money dialogs say «افتح على الحاسوب», except AM-28, 22c, 32. The laptop is the alarm; no web push.

Modules and roles (OWN has all): 1 «لوحة التحكم» OPS; SUP, FIN read; DATA → AD-09 · 2 «غرفة العمليات» OPS; SUP read + compensation; FIN read · 3 «الخريطة الحية» OPS; SUP read · 4 «سجل الطلبات» OPS; SUP read; FIN corrections · 5 «المطاعم» OPS; SUP read; FIN statement tab + read-only header; DATA menus without prices · 6 «الكباتن» OPS (money read-only); SUP read; FIN money tabs · 7 «الزبائن» OPS; SUP compensation; FIN dues · 8 «الدعم» OPS, SUP; FIN disputes · 9 «المالية» FIN · 10 «التسويق» OPS read; FIN costs; DATA banners · 11 «المناطق والتسعير» OPS, FIN read · 12 «المحتوى» OPS read; SUP FAQs, replies; DATA categories · 13 «الإعدادات», 14 «فريق الإدارة», 15 «سجل التدقيق» OWN only · 16 «التقارير» by role. Hassan sees 1–12 and 16; his shift path is 1–4, 7–9.

**Interrupts, top wins:** (1) AD-06 modal, blocks · (2) signed out → AD-01 with reason, drafts kept · (3) AD-04 overlay over the dimmed page until click · (4) AD-05 bar after 3 s down, data marked stale · (5) AD-11 top-bar state · (6) AD-12 tray + repeating sound · (7) warning: chime, bell, toast 8 s · (8) info: bell only · (9) K banner inside an open dialog · (10) AM-98 page banners, toasts ≤ 3. Never a modal for an alert (Pr3).

**Landings:** desktop notification → AD-14 on the current page · alert action → its target, dialog open (FL-05) · search → order, ticket, AD-63, AM-05, AM-11 · URL without permission → AD-07 · after session end → AD-01, then the URL.

## Flows

Actors: H Hassan, OWN, SYS, RS restaurant, CP captain, CU customer.

### FL-01 to FL-04 Access and shift · Pr1, Pr5, O1

- **FL-01 sign-in (§5.1):** any URL → AD-01 (return path kept) → Q → return path or dashboard (DATA → AD-09); recipient → AD-04. Wrong or locked (5th failure, 15 min) → «بيانات الدخول غير صحيحة، أو الحساب مقفل مؤقتًا.», login kept. Network → X. Backup code used → «بقي {n}» notice.
- **FL-02 setup (§5.1.3):** OWN creates the user → AM-82 link once → 02a → 02b → 02c (min 10) → 02d; «حفظتها» gates «متابعة» → AD-01. `link_invalid` (24 h, used) XF: ask the owner for a new link; `enrolment_not_started` → 02a; `account_locked` XF.
- **FL-03 session (§5.2):** only user input is activity. 28 min idle → AD-06 «هل ما زلت هنا؟» + chime + «متابعة» (≥ 20 s). 10 min before 12 h → countdown warning that alerts stop unless he signs in again, re-sign-in in a dialog; a shift is ≤ 12 h. Ended → AD-01 with the reason (idle, 12 h, ended by the owner). Dialog inputs and desk drafts come back after sign-in and are re-previewed.
- **FL-04 shift start (§11, R2, K1, K4):** AD-04 → AD-20a lines with counts and links: status and mode · restaurants open, open without a receiving device · captains online, available, blocked for cash (AM-33) · open criticals · tasks (applications, shortfalls, Thursday, Saturday). Not recorded.

### FL-05 Alert lifecycle (§7.3, §9.1.3) · Pr1, Pr3, O1

```mermaid
sequenceDiagram
  participant SYS
  participant P as Panel
  participant H as Hassan
  SYS->>P: alert.raised
  P->>P: critical → AD-12 + beep every 3 s (hidden tab: desktop notification)
  H->>P: primary action (acknowledges) or «استلام»
  SYS-->>P: acknowledged → «استلمه حسن 14:02»; sound stops when none unacknowledged
  SYS-->>P: condition clears → resolved → history
```

Ranking: severity, then unacknowledged, then age; acknowledged ones under «قيد المعالجة». One card per order, reasons stacked; age «منذ {د:ث}» and holder on each (O1: critical acknowledged ≤ 1 min).

Alert → primary (secondary) · tags:

- **Critical:** «مطعم لم يقبل» → AD-32 (call) · F3, R1. «طلب بلا كابتن», «جاهز بلا كابتن» → AD-34 (map; call customer, AD-43 + code) · F5, K1. «انقطع اتصال كابتن أثناء طلب», «كابتن لا يستطيع إكمال الطلب», «طوارئ كابتن» → call captain (AD-35 or AD-36; map) · F10, K3. «المطعم لم يؤكد التعديل» → call (AD-51) · F7. «تذكرة عاجلة» → AD-66 · F9, F15. «صنف نفد بعد القبول» → call customer (AD-42, 43, 52) · F7, R6. «خلاف على مبلغ الاستلام» → call restaurant (captain, AD-51) · F9, R4. «لا يمكن إرسال رموز الدخول» → OWN AM-72, OPS calls the owner · F1, C1.
- **Warning:** «تحضير متأخر» → AD-41 · F6, R3. «كابتن ينتظر عند المطعم» → call restaurant · F8. «توصيل متأخر» → call captain (AD-41; line «أُرسل الاعتذار للزبون {الوقت}») · F11. «زبون لا يرد» → call customer (AD-53, AD-38) · F12, C5. «نقص في التحصيل» → AD-54 (FIN without order access → AM-11.7) · F13, K4. «كابتن بلغ حد العهدة» → AM-11.7 · K1. «مطعم أوقف تلقائياً» → AM-05.2, resume focused · R1. «مطعم مفتوح بلا جهاز استقبال» → call (pause, AM-05.4) · R2. «رقم إرسال الرموز متوقف» → AM-72 · C1. «مطعم متأخر في التسوية» → AM-27 → AM-28 (AM-29, call) · F17, R5.
- **Information:** compensation approval → approve inline (edit, reject, AD-24). Application, probation end, document expiry, acceptance review → AM-13, AM-11.5, AM-13, AM-11.9 · K5. Stale rate → AM-36 with the edit open · O2. Large price change → AM-06e · C4. Delivery far from the address → order (call captain) · F14, C2.

### FL-06 Restaurant does not answer (F3) · R1, R2

0: placed, RS rings; SLA «ضمن الحد». 2:24: «قارب الحد». 3:00: critical + sound; RS told ops will call. 3–7: H calls → AD-32 (prep chips) → resolved; RS and CU see the acceptance. Branches: RS accepted meanwhile → K «قبله المطعم من جهاز {…} — لا حاجة لإجراء»; busy or out of item → AD-33, CU gets the reason + similar restaurants. 7:00: auto-cancel, CU apology; the 3rd of the day → auto-pause.

### FL-07 No captain (F5) · K1, K2, O1

```mermaid
flowchart TB
  S[accepted] --> M{mode}
  M -->|manual| N[«بحاجة لتعيين»]
  M -->|auto/mixed| O[offers 45 s] -->|mixed: 5 failed| N
  O -->|accepted| A[assigned]
  N -->|+5 min critical| PK[AD-34]
  PK -->|offer| OF[countdown] -->|accepted| A
  OF -->|declined / expired| N
  PK -->|only cash too high| OV[«إرسال عرض رغم ذلك»] --> OF
  PK -->|none| E[reasons] -->|ready +15 critical| CALL[call customer]
  CALL -->|wait| T[AD-41]
  CALL -->|cancel| C[AD-43 platform + AD-45]
```

Picker: nearest first; distance, ETA, vehicle, orders today, cash «{n} من {حد}», acceptance; greyed rows say why; «تحديث» + age. `captain_has_offer`, `captain_not_eligible`, `order_not_assignable` → K, list refreshed. Map path AD-60a → AD-60c. Placed orders cannot be assigned. RS and CU see the captain.

### FL-08 to FL-13 Kitchen and road

- **FL-08 prep late, captain waiting (F6, F8, R3):** prep end +10 → AD-41 (+5…+20, now → after, rounded to 5) → CU new time. Waiting 10 min → call; detail shows «ينتظر منذ {د} د» and «أجر الانتظار منذ {الساعة}» apart.
- **FL-09 item ran out (F7, R6):** critical; CU told ops will call; CP pickup blocked. Call → AD-42 (preview per party; notified CU, RS, CP) · AD-43 · AD-52. Added items → RS rings until it acknowledges; 3 min → alert → call or AD-51.
- **FL-10 edit (§9.3.3, Pr2):** before pickup: quantities, add, fee, extra prep when ready (→ accepted). After pickup: lower quantities or fee + responsible party (not customer) → «المبلغ الجديد للتحصيل». `pickup_request_open` K; line codes V.
- **FL-11 pickup dispute (F9, R4):** call both → AD-51 lines prefilled per currency → preview of what the captain paid and what the restaurant is credited → picked_up; RS and CP told. `item_report_open` K. After confirmation (≤ 10 min): urgent ticket → FL-24.
- **FL-12 captain cannot finish, emergency, GPS (F10, K3, K5):** call. Before pickup → AD-35: fault, «هل أعاد المطعم المبلغ للكابتن؟», preview, redispatch or AD-34. After → AD-36: note, captains by distance from the first; second captain «لا تدفع شيئاً»; CU told the new captain. Food lost → AD-38. GPS failed at the restaurant → AD-40, RS told.
- **FL-13 late delivery (F11):** +20 warning, automatic apology, call, AD-41; +45 late code.

### FL-14 to FL-19 Door and money · Pr2

- **FL-14 customer not answering (F12, C5):** CP pings 3 × 5 min, presses «الزبون لا يستجيب» → warning → call: coming → AD-53 (≤ 300 chars to CP) · fake → AD-38 (customer party; dues, block, strike, food with captain; `dues_rule_unset` XF) · other → «تعذّر التسليم» with party.
- **FL-15 outcome, collection, shortfall (F13, K4):** AD-38 outcome → party → food → amount → reason → preview, «مؤقت حتى تسجيل التحصيل» when > 0 → «بانتظار تسجيل التحصيل» until CP records or AD-39. Short beyond rounding → AD-54 (captain, customer, platform). No change at all: no spec path.
- **FL-16 record delivery:** AD-37 with lines and change the captain reports by phone → delivered, same entries as the app.
- **FL-17 cancel:** AD-43 reason → party → «تم تحضير الطعام؟» → cash question → captain pay → customer code → preview (merchant credit as operating cost when not at fault; strike if customer) + notified CU, RS (rings until acknowledged), CP → «تأكيد الإلغاء». Version change → re-preview. `captain_pay_unset` XF.
- **FL-18 compensation (§6.4):** AD-45 or AD-63l (tied to an order): amount or % → reason → line with the amount allowed without approval → within cap: code sent · above: AD-24 approve, edit, reject → CU told after approval. Hassan's cap 30 %.
- **FL-19 change outcome, correction:** AD-44 (OWN, ≤ 7 d) shows what is undone and posted; closed → XF pointing to AD-55 (FIN: account, currency, direction in words, amount, reason).

### FL-20 to FL-31 Around the order

- **FL-20 call (§5.4, D3, C3, Pr6):** masked «0944 *** 123» + «اتصال» → one press reveals (logged: who, when, order, party) → large LTR digits + «نسخ» + `tel:`; on a laptop Hassan dials on his phone. Customer, recipient: OWN, OPS, SUP; captain, restaurant: OWN, OPS. «لا رقم مسجّل». Same control on alert cards, AD-60a, AD-63.
- **FL-21 map (§9.4):** captain card → AD-60c → assign; positions every 10 s.
- **FL-22 history (§9.5):** filters (phone: OWN, OPS, SUP) → AD-14 read-only + corrections; export ≤ 366 d, ≤ 50 000 rows.
- **FL-23 customers (§9.8):** search (phone, ≥ 2 letters) → AD-63 → dialogs with reasons; dues need an open drawer → AD-64.
- **FL-24 tickets (§9.9, F15):** SLA «ضمن المهلة / قاربت / تجاوزت» → assign, «بانتظار رد», note, canned reply → resolve with preview: general (code or approval, free re-delivery, nothing) · pickup dispute (captain pays the difference, ledger correction, payment correct) · price · appeal → message to the party; or AD-66b. A failed re-delivery reopens it.
- **FL-25 emergency stop (§9.1.6):** AD-21 reason, messages, auto-resume → top bar, every app's banner, order badges; AD-21b resume ± «الخدمة عادت» to customers who tried to order.
- **FL-26 live connection (§4.2, Pr5):** 3 s down → AD-05 + «آخر تحديث» per section; polling continues and the sound follows it. Offline → no-internet text, data may be old, online-only actions disabled. Restored → re-read, «عاد الاتصال» 3 s.
- **FL-27 permission (§6):** deep link → AD-07 names the roles needed and says the owner grants them; command 403 or socket 4001 → «لم تعد لديك صلاحية لهذا الإجراء», session re-read.
- **FL-28 wrong address (F14):** alert → timeline with reason and distance → call; the field flow is the captain's. **FL-29:** F16 → AM-F11; F17 → AM-F13. **FL-30 phone (§7.5, Pr4):** own session, AD-04, alerts tab, simple actions; never the only alarm. **FL-31 search:** grouped, customers masked; E1 «لا نتائج.».

### AM-F01 to AM-F05 Restaurants · R1, R2, R5, R6

- **AM-F01 onboarding (§9.6.3):** AM-02 → AM-03, steps save alone (a resave never duplicates); another role's step read-only «يكمله: {الدور}»; step 4 (OWN) shows commission, end date, Saturday terms (R5). AM-04 checklist of 9, each gap links to its step; images < 80 % → AM-D08; device check comes from the restaurant app. AM-D09 test mode (test order, no commission) → AM-D10 → active; `checklist_incomplete` K marks the item.
- **AM-F02 menu (§9.6.6):** saves per row; AM-06a before/after → push #21, refused rows listed; AM-06c ≤ 2 MB → report → dry run → commit, never deletes. DATA never edits prices after activation.
- **AM-F03 change request (§9.6.7):** AM-07 (late > 24 h) → AM-08 before/after + preview → approve (corrections, crop) or AM-D07 → push #22. `request_changed` K reloads; `category_pending` → approve it first.
- **AM-F04 status (§9.6.5, F3):** auto-pause after 3 unanswered → AM-05.2 «أُوقف تلقائياً منذ {الوقت}» + resume. AM-D01 pause (15/30/60/until/until resumed; push #23; ops pause overrides), AM-D02 holiday, end busy. Live on `restaurant.state_changed`; K when the restaurant changed it.
- **AM-F05 account:** AM-D03–05; one global pin weight; max orders, currencies inline. AM-D06 «الطلبات الجديدة من {الوقت}: {قديم}% ← {جديد}%». AM-D11: `balance_not_zero` → AM-28; `orders_unfinished` → board filtered.

### AM-F06 to AM-F10 Captains · K1, K4, K5

- **AM-F06 application (§9.7.1–2):** new → review (documents, duplicates by ID, phone, plate; push #29) → interview → kit stage → active; or waitlist, rejected (30 d). Kit stage: kit (OPS) → deposit and cash limit on AM-31 (FIN) → contract (OPS) → activate; a pure OPS user sees «ينتظر المالية: التأمين، حد العهدة». Early exit → OWN. `wrong_stage` K with the missing list.
- **AM-F07 actions (§9.7.5):** AM-D20/21 suspend (last-order mode mid-order, push #26) · D22 force offline now or after this order · D24 release device · D25 cash limit · D23 grace (also on AM-11.7, push #18) · D26 message (24 h, push #24).
- **AM-F08 to F10:** violation AM-D27 → suggested step (90 d) → push #25 with «اعتراض» → appeal ticket → accept or reject. Probation 3 d before its end → AM-11.5; document 30 d before expiry → AM-13. Offboarding AM-D28 → AM-14: kit → custody zero (AM-21) → earnings (AM-25) → deposit refund or AM-D33 → close account last; `active_order`, `kit_not_checked` K.

### AM-F11 Hassan's drawer day (§9.10.3, §11) · K4, O1, F16, Pr2

```mermaid
flowchart TD
  A[AM-20] --> B{open session?}
  B -->|no| C[AM-22a float] --> D
  B -->|yes| D[drawer bar]
  D --> E[AM-21 custody: earlier days / today] --> F[lines → review] --> G[confirm] --> H[AM-32; CP push #19]
  H --> D
  D --> I[AM-22b counted vs expected + note] --> J[AM-23]
```

1. Custody only; earnings never here (K4). `above_custody` V. Negative custody → the desk pays back, never above drawer cash (`drawer_short` K). Cross-currency (FIN, OWN) at the shown rate and age; `rate_changed` K.
2. A difference stays open custody: «يبقى عليه {المبلغ} — يبقى محجوباً بعد 06:00». The receipt shows counted vs expected; the captain's «عهدتي» gets «فرق عدّ في المكتب» + «اعتراض» → ticket; FIN resolves with AM-38.
3. Grace AM-D23; OWN bulk grace AM-D29 for one business day.
4. Close: a variance needs a note; an open draft blocks closing.
5. Alert mid-count: banner, order beside, the count stays.
   Timers: cutoff 06:00, online grace 4 h, reminder 22:00. Measure: variances per 100 orders.

### AM-F12 to AM-F16 Settlements and ledger · K4, R5, F17, O2, Pr4, Pr5

- **AM-F12 Thursday (§8.5.5):** AM-24 payday or read-only (OWN off-cycle AM-D30). AM-25: custody first, instalment, earnings, negative policy, payout currency, net «يسلّم / يستلم» → confirm → AM-26, push #20. `balance_changed`, `rate_changed` K; `nothing_due` E2. Missed: balance kept.
- **AM-F13 Saturday (§8.7, §7.5):** 06:00 statement → push #30 → AM-27 overdue first. Office: session, method, partial allowed; `above_balance`. Field on a phone: AM-22c zero float → AM-28 one field per currency → review → confirm; online only, one key, a timeout retries; still failing → nothing recorded, the cash is recorded at the desk as «زيارة ميدانية بواسطة: {الاسم}». RS gets the receipt at once (push #31). +2 days unpaid → alert OWN, FIN, push #32, RS banner; no automatic pause.
- **AM-F14 deposits:** taken at the kit stage; refunded in cash or withheld after the kit step.
- **AM-F15 rates (§9.10.4):** stale > 24 h → AM-36; change > 10 % → AM-D35; «يُطبّق على الطلبات الجديدة فقط»; desk previews show «السعر منذ {n} س».
- **AM-F16 manual entry:** account → «له / عليه», amount, reason → before → after; order journals `not_reversible` → AD-55.

### AM-F17 to AM-F21 Setup and control · C7, Pr2, Pr6

- **Marketing:** promo cost to FIN and OWN only; banner ≥ 1200×500, crop, phone-width preview; home sections incl. the reorder section type; mass push count → AM-D37, audience fixed at confirmation, `audienceChanged` K.
- **Zones and pricing:** zones now (open orders unaffected); fees on new quotes; pay table ≥ 7 d (AM-D34); peak raises now, lowers at window end (push #23); base currency locked after the first order.
- **Content, settings:** each reason list shows «يظهر في: …»; terms AM-D38 list the apps that re-accept. Each setting card shows «يؤثر على:» apps and screens and «يسري:» now, new orders or next session (App. A); money settings ask a reason; AM-D39, AM-D40.
- **Team, audit, reports:** setup link shown once (AM-82); AM-D41; audit diff «من … إلى …»; reports by role → AM-95.

## State tables

Baseline for every screen unless overridden. n/a: D-os, except desktop notifications.

L skeleton, header first · R data kept, «آخر تحديث {HH:MM}» · P «تعذّر تحميل هذا الجزء» + retry · E0 first step + main action · E1 no results + clear filters · E2 «لا شيء مستحق» · O AD-05, writes disabled · Q «جارٍ الإرسال…», same key · X the code's sentence + retry · XF config gap + who fixes it · V beside the field · D-role hidden, page → AD-07 · K now vs seen, inputs kept · T FL-03 · S toast, money: receipt.

Overrides and domain states:

- **AD-01, 02:** one refusal text; nginx 429 → wait a minute; T reason line; codes shown once.
- **Frame:** AD-04 also asks for desktop notifications; denied → user-menu line: alerts sound only while the page is open; tray ≤ 3 cards + «و{n} أخرى»; all acknowledged → «قيد المعالجة: {n}», silent; a city switch closes another city's order.
- **AD-20:** main action = the top alert's; no rate → money tiles explain a currency lacks a rate; SUP, FIN without switch and stop; stop on → strip + resume; AD-20a lines red when action is needed.
- **AD-22:** card = severity word + icon, label, subject, age, holder; K acknowledged elsewhere → holder, resolved → «أُغلق التنبيه»; E2 «لا توجد تنبيهات مفتوحة»; X: sound continues from the last known criticals.
- **AD-30:** columns «بانتظار المطعم → قيد التحضير → جاهز → مع الكابتن → الكابتن وصل», «{n} (متأخر {m})»; time m:ss under 10 min, then «12 د»; SLA «ضمن الحد / قارب الحد / تجاوز الحد»; badges «زبون جديد», «كود خصم», «ملاحظة», «طلب ثانٍ اليوم», «معدّل», «تجريبي», «بحاجة لتعيين», «بانتظار تأكيد الاستلام», «صنف نفد», «إيقاف طارئ», «بانتظار تسجيل التحصيل», «بانتظار العمليات», «طوارئ كابتن», «لها تذكرة», handover, captain waiting, re-delivery; O cards dimmed after 30 s; phone: status tabs, late first.
- **AD-31:** RTL progress, promised vs expected, track null «لم يبدأ البحث بعد»; AD-31a: placed → AD-32 · no captain → AD-34 · dispute → AD-51 · item → AD-42 · no answer → call · collection → AD-39 · shortfall → AD-54 · emergency → call captain; K «تغيّر الطلب الآن: {الحدث}»; P map; SUP: compensate, call, note, ticket, resend; FIN read + AD-55; finished read-only; test «لا عمولة».
- **AD-58, AM-P3 dialogs:** inputs → reason → preview per party in currency + base («الكابتن: يُخصم {…}»), «مؤقت», «سيُبلَّغ: …»; L «جارٍ حساب الأثر المالي…»; P an unknown line blocks confirm; X «لم يُحفظ الإجراء — تعذّر الاتصال», same key; K «تغيّر الطلب: {الحالة الآن}. راجع المعاينة من جديد» or no longer available; T restore + re-preview.
- **Order dialogs:** AD-34 E0 no captain online, greyed reasons (busy, cash limit, blocked for cash, fake location, out of zone, vehicle, amount above cash, offline), offer countdown · AD-32 prep within limits · AD-33 items «حتى الغد» · AD-36 open handover replaced · AD-37, 39 lines, change, shortfall reason · AD-38 fake ⇔ customer, food returned only with the restaurant · AD-41 arrived not allowed · AD-49 `nothing_to_resend` · AD-50 auto only · AD-56, 57 `no_device`, `not_online`.
- **AD-21, 24, 60, 61:** `already_stopped` shows who; attempts every 30 s · K `compensation_decided` · WebGL fail → lists only; O positions frozen, «آخر موقع قبل {د} د» · `too_many_rows` → narrow the period.
- **AD-63, 65, 66:** K `active_order` (no close); dues without a drawer → desk link; closed → actions hidden · live `ticket.changed`; photo links re-requested after 10 min; dispute resolution OWN, OPS, FIN.
- **AM-P4 (AM-21, 25, 28, 30, 31, 38):** custody only for captains; preview amount, base, rate + age, what stays open; K `balance_changed` «تغيّر رصيد {الطرف} منذ المراجعة: {قديم} ← {جديد}», `rate_changed`, `drawer_short` (drawer cash shown), `nothing_due` E2; XF «افتح الصندوق أولاً» + inline open; D-role `not_payout_day`; O never queued; S «طباعة 80 مم / A4», «وصل إلى تطبيق {الطرف}».
- **AM-28 on a phone:** O «لا يوجد اتصال — لم يُسجَّل شيء بعد», amounts kept; XF open a field session inline; K paid at the office meanwhile.
- **Drawer:** none «لا توجد جلسة صندوق مفتوحة» (confirms disabled, grace works) · office open · field chip «جلسة ميدانية: {المبلغ}» · a draft blocks closing · live variance · K `session_open`, `session_closed`.
- **AM lists:** state words; page 2 P → retry row; E0 per list (AM-24 «اليوم ليس يوم الصرف»); AM-01 account ×5 × operating ×4; AM-10 six statuses + «منتهي التعاقد»; AM-12 seven stages + «مسودة»; AM-27 unpaid, partial, paid; AM-33 «محجوب», «مهلة حتى»; drawers L, X, K.
- **AM-05, 11, 13:** header action by state (paused → resume; draft → «متابعة الإعداد»; overdue → «تسجيل دفعة»; blocked → hand-in or grace; suspended → reactivate); one tab P; disabled commands «يملكها: المالك»; AM-05 draft, terminated read-only, pause source + until; AM-11 last-order mode, grace, contract phase, early exit; AM-13 missing list with who.
- **AM-03, 04, 06:** map fails → typed degrees; checklist «مكتمل / ناقص / معفى من المالك / غير متاح بعد» · E0 add a first category (up to 5); prices locked after activation with who can edit; import file errors stop, row errors listed.
- **Config:** per-card Q; read-only roles see disabled fields + who edits; «يسري في {التاريخ}»; AM-36 «سعر قديم»; AM-72 six sender states; AM-73 set / not set, never the value; AM-80 link once.
- **Exports:** preparing → «تنزيل» (5 min) → «انتهت صلاحية الرابط»; `too_many_rows` → shorter period; 10 min → failed + retry; unknown audit code shown as «إجراء ({الرمز})».

**AM-D catalogue** (action — roles · reason R, R2 with a second press · money preview · notified · K or refusal; a part is left out when none):

- D01, 02 pause, holiday — OWN, OPS · R · devices #23 · `suspended`
- D03–05 suspend, reactivate, hide — OWN, OPS · R (hide none) · owners · `terminated`
- D06 commission — OWN · R · old → new from {time} · owners #33
- D07 reject change request — OWN, OPS · R · owners #22 · `request_changed`
- D08–10 waive images, test mode, activate — OWN; OWN, OPS · test cost to platform · owners · `checklist_incomplete`
- D11 terminate restaurant — OWN · R2 · balance must be 0 · owners, devices out · `balance_not_zero`
- D12 sign out device, remove account — OWN, OPS · R · that device
- D13, 14 bulk price, import — OWN, OPS, DATA before activation · before → after · owners #21 · `price_reaches_zero`
- D20–22 suspend, reactivate, force offline — OWN, OPS · R · captain #26 · `offboarding`
- D23, 29 grace, bulk grace (OWN) — OWN, FIN · R, R2 · custody stays due, count · captains #18
- D24, 26 release device, message — OWN, OPS · R, none · captain #24 · `no_device`
- D25 cash limit — OWN, FIN · R · usage vs new limit · captain
- D27, 28 violation, terminate captain — OWN, OPS · R, R2 · what remains · captain #25 · `active_order`
- D30 off-cycle payout — OWN · R · AM-25 preview · captain · `not_payout_day`
- D31 close drawer with variance — OWN, FIN · note · variance · `note_required`
- D32, 33 reverse entry, withhold deposit — OWN, FIN · R · before → after, to revenue · party · `not_reversible`
- D34, 35 pay table, large rate change — OWN; OWN, FIN · R · sample trip, old → new % · captains #22
- D36, 37 delete banner or cancel push, mass push — OWN, DATA; OWN · — · {n} customers · `audienceChanged`
- D38–40 terms, minimum version, maintenance — OWN · — · users of the app · `terms_unchanged`
- D41 disable, sign out, reset TOTP — OWN · — · that user · `last_owner`

## Coverage

| Part                     | ✅  | ⚠   | ❌  |
| ------------------------ | --- | --- | --- |
| Spec sections (93 rows)  | 83  | 10  | 0   |
| States, outcomes, timers | 84  | 4   | 0   |
| Error codes by class     | 32  | 7   | 0   |
| Realtime, push landings  | 16  | 4   | 0   |

- §5.4, §4.5: reveal and note routes. §9.8: profile compensation, address map.
- §9.6.7 crop, §9.7.4 kit tab and complaints, §9.12.1 new city and office pin, §9.12.2 heatmap, §9.14 provider keys: build.
- §14 DoD: permission matrix test L.2.
- Track null label, «لم يُضغط جاهز» placement, edit-unacknowledged badge: spec wording.
- Export failed state: server. Error sentences (status by HTTP, force offline, FX, peak, office; `stale_location` for OPS): map each code.
- Push landings #18, #21–#24: other surface files. Cash-limit and OTP alert links: build. `platform.*` events unused.
- Open for the owner: remaining backup codes; forced vs disabled sign-out (one 4501); a re-reveal logged once per panel session; who sees restaurant phones; FIN grant for the shortfall alert.

## Decisions (owner, 2026-12-02)

- OD-1 Sound gate: overlay over the dimmed page.
- OD-2 Session: user input only; idle check with chime at 28 min; warning 10 min before 12 h, re-sign-in in a dialog; a shift ≤ 12 h (FL-03).
- OD-3 Phone: monitoring and simple actions; money dialogs on the laptop except the field settlement; the laptop is the alarm; no web push.
- OD-4 Alerts: unacknowledged first, one card per order, main action acknowledges, age shown (FL-05).
- OD-5 The no-answer alert opens on the captain's press; wait, fake or failed (FL-14).
- OD-6 Call: one-press logged reveal, large number, copy, `tel:` (FL-20).
- OD-7 Shift-start block on the dashboard (FL-04).
- OD-8 Board badges added (captain emergency renamed); no assignment while placed; service-back push audience kept; mode switch in the top bar; permission page; order panel over any page.
- AM D-1 Desk difference shown to the captain (as captain D5).
- AM D-2 Field visit: no offline recording; retry, else record at the desk.
- AM D-3 Settings show affected apps and when; confirm minimum version and maintenance.
- AM D-4 Roles as the Navigation table: OPS, FIN read defaults and dispatch rules; DATA edits active menus except prices; FIN statement tab + read-only header; OPS reads custody, block, grace.
- AM D-5 Alerts never leave the desk; draft kept.
- AM D-6 Dues on the desk tab and the profile; one global pin weight; built-only additions kept; `/ratings` into AM-11; inactive city later; receipt and journal wording in phase 5.

## Follow-ups

- AP §5.2 + identity module: activity from user input only; idle and 12 h warnings.
- AP §9.1.3: no-answer alert as CA §9.9.
- AP §9.2.1: live sub-state badges, «طوارئ كابتن».
- AP §9.3.2: no assignment while placed. AP §9.1.6: service-back push audience.
- AP §6.1: permission page. AP §6.2–6.3 + server grants: AM D-4.
- AP §7.5: phone action list.
- AP §9.14, App. A: affects and applies-when lines.
- AP §9.6.5 one pin weight; §9.10.3 tab 4 also on the profile; §9.7 built-only additions; ratings in the profile.
- `/spec` CA §10.3 + AP §9.10.3: desk count difference and its ticket type.
- operations module: logged customer and recipient reveal; internal order note.
- admin app: AD-05–07, 12, 14, 37, 40, 51; mode switch; alert landings and actions.
- admin app: desk tabs, drawer bar, drafts; AM-28 phone layout; drawers; error sentences.
- exports: failed state after 10 min.
- Owner: what an inactive city stops (`last_active_city`).

## Sources

- Specs: AP §0–§17, App. A–C; CA §9.9, §10.3; domain 01, 03, 04, 08–10; architecture §6.1, §10.3; phases 00–02.
- Operations: [Bringg (2024-02-04)](https://help.bringg.com/docs/a-day-in-the-life-of-a-bringg-dispatcher), [Bringg alerts (2024-04-08)](https://help.bringg.com/docs/resolve-delivery-problems-by-checking-alerts-1), [Uber on-call dashboard (2017-11-02)](https://www.uber.com/blog/software-engineers-on-call-dashboard), [Shipsy reconciliation (n.d.)](https://knowledge.shipsy.ai/help/finance-operations-advanced/rider-reconciliation-of-cash-and-non-cash-collections--ier6okvo), [alarm fatigue, BMC Nursing (2025)](https://pmc.ncbi.nlm.nih.gov/articles/PMC12181921/).
- States: [NN/g (2018-02-18)](https://www.nngroup.com/articles/confirmation-dialog/), [Carbon](https://carbondesignsystem.com/patterns/empty-states-pattern/), [GOV.UK](https://design-system.service.gov.uk/patterns/validation/), [Stripe](https://docs.stripe.com/api/idempotent_requests), [Stream](https://getstream.io/chat/docs/sdk/react/v15/features/app-experience/connection-status/), [MDN 412](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status/412), [WCAG 2.2.1](https://www.w3.org/WAI/WCAG22/Understanding/timing-adjustable.html) (n.d., read 2026-12-02).
