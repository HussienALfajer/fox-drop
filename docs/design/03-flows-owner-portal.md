# Phase 3: Owner portal flows

Approved by the owner on 2026-12-02. Shared rules (state codes, tags, marks, cross-surface rules) in [`03-flows.md`](03-flows.md); sources at the end.

Surface: `apps/merchant-portal`, «بوابة المطعم», desktop first and usable on a phone (RA §17). It never receives orders (RA §4.6): its centre is money and control of the restaurant (Abu Khaled, [`02-definition.md`](02-definition.md)). Hypotheses R1, R2, R5, R6; fail points F3, F6–F9, F15, F17.

## Screen map

Kind: P page, T tab, D dialog, Sh sheet (side panel on desktop), Po popover, O full-page state, B banner, C component.

| ID    | Screen                 | Spec §        | Status  | Note                     |
| ----- | ---------------------- | ------------- | ------- | ------------------------ |
| OP-01 | Sign-in, phone (P)     | RA §5.2, §17  | differs | SY/TR only; no return    |
| OP-02 | Sign-in, code (P)      | RA §5.2       | built   | Ops code variant         |
| OP-03 | Shell, top bar (C)     | RA §6.2, §17  | differs | 14 links; no pill or dot |
| OP-04 | Banner zone (B)        | RA §6.3       | differs | No priority or limit     |
| OP-05 | Status popover (Po)    | RA §7.2       | missing |                          |
| OP-06 | Live orders (P)        | RA §8.1–8.2   | differs | Hides cancelled; no ETA  |
| OP-07 | Order detail (P)       | RA §8.4, §8.9 | differs | Missing captain, steps   |
| OP-08 | Order problem (Sh)     | RA §8.19      | differs | Generic report today     |
| OP-09 | History (P)            | RA §8.18      | differs | ISO dates                |
| OP-10 | Status and hours (P)   | RA §7, §10    | differs | Hours on another page    |
| OP-11 | Long pause confirm (D) | D-9           | missing |                          |
| OP-12 | Holiday close (Sh)     | RA §10        | built   | Inline today             |
| OP-13 | Menu (P)               | RA §9.1–9.5   | built   | Tools as sub-pages       |
| OP-14 | Menu edit panels (Sh)  | RA §9.2–9.5   | built   | Inline forms             |
| OP-15 | Quick edit (P)         | RA §9.6       | built   |                          |
| OP-16 | Bulk price (P)         | RA §9.4       | built   |                          |
| OP-17 | Price log (P)          | RA §9.4       | built   |                          |
| OP-18 | Customer preview (P)   | RA §9.7       | built   |                          |
| OP-19 | Reports (P)            | RA §11        | built   |                          |
| OP-20 | Ratings (P)            | RA §13        | built   |                          |
| OP-21 | Account summary (P+T)  | RA §12.2      | differs | Tabs are own pages       |
| OP-22 | Statements tab (T)     | RA §12.3      | differs |                          |
| OP-23 | Weekly statement (P)   | RA §12.3      | built   | PDF by print, Excel      |
| OP-24 | Receipts tab (T)       | RA §12.4      | differs |                          |
| OP-25 | Receipt (P)            | RA §12.4      | built   |                          |
| OP-26 | «لدي استفسار» (D)      | RA §12.2      | missing | Needs entry ref          |
| OP-27 | Export control (C)     | RA §11, §17   | built   |                          |
| OP-28 | Staff tab (P+T)        | RA §14.1      | differs | Own page today           |
| OP-29 | Devices tab (T)        | RA §14.2      | differs | Own page today           |
| OP-30 | Add cashier (D)        | RA §14.1      | built   | Inline                   |
| OP-31 | Remove, sign out (D)   | RA §14.1–14.2 | built   | Browser confirm          |
| OP-32 | Windows pairing (D)    | RA §4.3       | built   |                          |
| OP-33 | Settings (P)           | RA §14.3      | differs | No restaurant info       |
| OP-34 | Support (P)            | RA §15        | built   |                          |
| OP-35 | Report a problem (Sh)  | RA §15        | built   | Live orders only         |
| OP-36 | Terms gate (O)         | RA §4.10      | built   | In place                 |
| OP-37 | Terminated shell (O)   | RA §5.5       | built   | Other paths blank        |
| OP-38 | Maintenance (B)        | RA §4.10      | missing |                          |
| OP-39 | Not found (O)          | —             | built   | No way back              |
| OP-40 | Not in the portal (O)  | api A.2       | missing |                          |
| OP-41 | Session ended (B)      | RA §5.3       | missing |                          |
| OP-42 | New version (B)        | D-9           | missing |                          |

42 IDs: built 19, differs 15, missing 8.

```mermaid
flowchart TD
  SI[OP-01/02] -->|next or /orders| SH[OP-03 Shell]
  SH --> ORD[OP-06] --> OD[OP-07] --> PRB[OP-08]
  SH --> HIS[OP-09] --> OD
  SH -.pill.-> POP[OP-05] -.-> ST[OP-10]
  SH --> ST --> HOL[OP-12] & CNF[OP-11]
  SH --> MENU[OP-13] --> MT[OP-14..18]
  SH --> REP[OP-19] & RAT[OP-20]
  SH --> ACC[OP-21] --> STS[OP-22] --> STM[OP-23] --> EX[OP-27]
  ACC --> RCS[OP-24] --> RC[OP-25]
  ACC & STM --> ASK[OP-26]
  SH --> TEAM[OP-28/29] --> TD[OP-30..32]
  SH --> SET[OP-33] & SUP[OP-34] --> REPF[OP-35]
  SH -.terms.-> TG[OP-36]
  SH -.terminated.-> TERM[OP-37]
  SH -.401.-> SI
```

## Navigation

- **Groups (D-1):** «الطلبات»: live, «السجل» · «المطعم»: «الحالة والأوقات», «القائمة», «الإعدادات» · «المال والأداء»: «الحساب» (summary, «الكشوف», «الإيصالات»), «التقارير», «التقييمات» · «الفريق»: «الموظفون والأجهزة» · foot: «الدعم». No home dashboard.
- **Widths:** ≥ 1024 px sidebar at the start edge, always open, active entry by text and shape (Pr1) · 768–1023 px rail with icon and short label (Pr6) · < 768 px bottom bar «الطلبات · الحساب · القائمة · المزيد» (D-2), «المزيد» opens the grouped list.
- **Top bar (RA §6.2):** restaurant name · status pill (word + remaining time → OP-05) · connection dot «متصل / يعاد الاتصال / منقطع» · support (call, WhatsApp) · owner menu (terms, sign out); on phone the last two fold into «⋯».
- **Landing:** the `next` path if it is a portal path, else «الطلبات».
- **URLs and back:** pages, tabs, filters and periods have URLs; details back to their filtered list, or its default from a link. Sheets close on Esc or back; typed input asks «تجاهل ما كتبته؟».
- **No ring, sound, push or notification list** (RA §17, D-3): owner events land as lasting states.
- **Interrupts:** 1 session ended → OP-01 + OP-41, `next` kept · 2 terminated → OP-37 · 3 terms pending → OP-36 in place, except OP-06/OP-07 · 4 banners.
- **Realtime:** `order.*` → board, open order · `restaurant.state_changed` → menu, pill, banners · `platform.app_changed` → banner 2 · reconnect → re-read all · money (no events) → re-read on open, focus, every 60 s.

**Banners** (two shown, rest behind «+{العدد}»; text + icon, never colour alone):

1. Offline: «لا يوجد اتصال بالإنترنت — المعروض آخر ما وصل {الوقت}»; channel down > 5 s: «الاتصال المباشر منقطع — نحدّث الطلبات كل 30 ثانية» (RA §4.7, D-9).
2. Maintenance: Content message; commands disabled, pages readable (D-7).
3. Emergency stop (RA §8.17).
4. Suspended, paused by ops, auto-paused: reason + call (RA §5.5, §7.2).
5. «لا يوجد جهاز يستقبل الطلبات في مطعمك الآن» → «الأجهزة» (D-9, R2).
6. Test mode «وضع تجريبي…» (RA §5.5).
7. Busy, limit or busy mode → «الحالة» (RA §7.3–§7.4).
8. Settlement overdue → «الحساب» (RA §12.6, F17).
9. Terms pending, OP-06/OP-07 only → «عرض الشروط».
10. «نسخة أحدث من البوابة متاحة» → «تحديث الصفحة» (D-9).

## Flows

Actors: O owner, C cashier (app), S server, OPS.

### FL-01 Sign-in and return (RA §5.2, §17; D-9; Pr5)

```mermaid
flowchart TD
  A[Any URL] --> B{session?}
  B -- yes --> Z[page]
  B -- no --> C[OP-01 ?next] --> D[send code]
  D -->|sent| E[OP-02]
  D -->|refusal| R[reason + next step]
  R -->|unavailable| F[ops code] --> E
  E --> G{sign-in}
  G -- ok --> H[next or /orders]
  G -- wrong_code --> E
  G -- expired, attempts_used --> D
```

1. Same steps and words as the apps, web layout; phone of any country.
2. Refusals: `not_registered` (+ contact), `restaurant_draft`, `owner_only` («استخدم تطبيق المطعم»), `resend_wait` / `hourly_limit` / `ip_limit` (countdown), `daily_limit`, `not_on_whatsapp`, `unavailable` (+ ops code), `invalid_phone`.
3. `wrong_code` with attempts left; `code_expired`, `attempts_used` → new code.
4. Success → `next` if same origin, portal route, not sign-in. Terms pending → OP-36 then the page. Terminated → OP-37 (D-6).

### FL-02 Session end (RA §5.3, S14)

30 days, no expiry warning (over 20 h, WCAG 2.2.1). Any 401 → OP-01 + OP-41 «انتهت جلستك أو سُجّل خروجك من متصفح آخر…», `next` kept; an open sheet's text is lost and said. Sign out → OP-01 (401 counts as done). Realtime 401 → stop reconnecting.

### FL-03 Terms gate (RA §4.10, S13)

Pending → banner 9 on OP-06/OP-07, OP-36 elsewhere. Accept → Q → S → asked page; 409 `terms_outdated` → K with the new text. Devices keep receiving. Not on the money-only shell.

### FL-04 Shell boot (RA §6.2–§6.3)

Parallel reads for the banners, each failing alone (its banner hides). Channel `merchant:{restaurantId}`; drop > 5 s → dot and banner 1, polling 30 s.

### FL-05 Live board, read-only (RA §17, §8.1–§8.2; F3, F6, F8; R1)

1. Page line «لاستقبال الطلبات استخدم تطبيق أندرويد أو ويندوز».
2. ≥ 1024 px four columns «جديدة» → «قيد التحضير» → «جاهزة» → «مع الكابتن», counts and late counts; narrower: four tabs, no auto-switch.
3. Cards per RA §8.2 without the main button; captain line with «يصل خلال {د} د»; late shown by the word «متأخر» too (Pr1).
4. Only action: open detail. O sees the auto-cancel countdown (F3) while C sees the ring and OPS the 3-min alert.
5. Cancelled after acceptance: read-only «أُلغي — بانتظار تأكيد جهاز المطعم» until acknowledged; delivered leaves at once (D-5).

### FL-06 Order detail and problem (RA §8.4, §8.9, §8.19, §12.7; F7, F9, F15; Pr2)

1. `unknown_order` → «لم نجد هذا الطلب.» + back.
2. Shows: status, timer, badges; customer first name, area, notes; items with ops marks; items value «يدفعها لك الكابتن نقداً عند الاستلام» with equivalents and pickup currency lines; commission, «صافيك من الطلب», never fee or customer total. Captain block, no call (RA §5.4). Timeline: ready, captain arrived, pickup confirmed by whom, edits, cancel reason. Outcome with its money effect (RA §8.11).
3. OP-08 (D-4): call ops · WhatsApp «بخصوص الطلب #{رقم}» · quick reason (App. C row 3) → ticket on the order, urgent while active.
4. Changes while open → updates + «تغيّرت حالة الطلب الآن».

### FL-07 Status (RA §7.1–§7.3; Pr3, Pr4)

1. Pill → OP-05, or OP-10: state, remaining time, next schedule change, active orders vs limit.
2. Pause 15 / 30 / 60 min in one tap; «حتى أعيد الفتح» → OP-11 «لن تصلك طلبات حتى تستأنف بنفسك. متابعة؟». Q → S: every device updates; customers see the pause.
3. Paused by me → one action «استئناف الاستقبال». Busy mode +10 / +20 min while open, no chime.
4. Held by ops, auto-paused, suspended → disabled with reason + call. Closed by schedule → «مغلق — يفتح {…}», no pause.
5. Refusals (`invalid_pause`, `paused_by_operations`, `restaurant_suspended`, `restaurant_closed`, `invalid_busy_extra`) → K naming the cause.

### FL-08 Holiday (RA §10)

From (optional), to, message ≤ 100 → V → OP-11 with dates in words → «إجازة حتى {التاريخ}»; «إنهاء الإغلاق» while set.

### FL-09 Hours, prep, limit (RA §10, §7.4)

Week from Saturday, periods per day → `invalid_schedule` (overlap, < 30 min) on the day. Default prep, active-order limit (off, 1–50) → V. Admin-set fields read-only with «طلب تعديل» → OP-35.

### FL-10 Menu (RA §9; R6)

1. Categories → items → groups; rows show availability, hidden, window, pending requests.
2. Availability «حتى الغد» / «حتى أعيده» / «تشغيل»: immediate, no confirm.
3. Price: parity reminder → publishes now (≥ 30% alerts ops). V: `invalid_price`, `price_reaches_zero`, `not_in_base_currency`, `rounding_unit_missing`.
4. Text, photo, new item, category, group → change request with «سحب الطلب»; decided meanwhile → K «سبقك قرار FOX DROP على هذا الطلب».
5. Admin price change → row mark «عدّلت FOX DROP السعر» linking to the log until seen.

### FL-11 Bulk price (RA §9.4)

Scope, percent or amount, direction → «معاينة» (before/after, rounding, refused rows) → editing disables «تأكيد التعديل» → «تم تعديل {n}».

### FL-12 Reports, FL-13 History, FL-14 Ratings (RA §11, §8.18, §13)

- Reports: «اليوم» default, presets, custom ≤ 366 days, business day from 06:00; current vs previous as text + arrow; busy minutes «غير متاحة بعد»; `no_base_currency` → XF.
- History: today + 7 business days; dates, status (9), number in the URL; owner columns value, commission, net; «عرض المزيد»; row → OP-07, back keeps filters; `too_many_rows` → «اختر فترة أقصر».
- Ratings: periods, stars, no names, no replies.

### FL-15 Saturday account (RA §12; F17, R5; Pr2)

```mermaid
sequenceDiagram
  participant S as Server
  participant O as Owner
  participant F as FIN
  Note over S: Sat 06:00 statement snapshot
  S-->>O: statement «غير مسدّد»
  O->>O: OP-21 balance; OP-23 lines with reasons; PDF, Excel
  opt a line is unclear
    O->>S: OP-26 inquiry on the line
  end
  O->>F: cash at the office or to a visitor
  F->>S: settlement, partial allowed
  S-->>O: receipt; «مسدّد جزئياً» or «مسدّد»
  Note over S,O: Sat + 2 days unpaid: banner 8, no auto-pause
```

OP-21: balance (owed, «لك», settled), date, overdue line, commission and scheduled change (S15), today's cash from captains per currency, this week by business day with exceptions: order, reason (RA §12.5), who decided. Each money line links to its order. Receipt safety note (RA §12.4) above the list and on each receipt.

### FL-16 «لدي استفسار» (RA §12.2, §15; R5)

On any entry or statement header → OP-26: subject filled (statement or entry, order, amount), note ≤ 300 required, photo optional → «T-{n}» → «بلاغاتي» as a money inquiry carrying the entry or statement reference (D-8). Measure: tickets per statement.

### FL-17 Export (RA §17, §12.3)

```mermaid
stateDiagram-v2
  [*] --> Idle
  Idle --> Requesting
  Requesting --> Pending: 202
  Requesting --> Refused: invalid_period, too_many_rows, no_base_currency
  Pending --> Ready: poll 2 s
  Pending --> GaveUp: 10 min
  Ready --> Expired: 24 h
  Expired --> Requesting
  GaveUp --> Requesting
  Refused --> Idle
```

A new period resets it. Statement PDF = A4 print of OP-23; on phone, save as PDF. Offline → disabled.

### FL-18 Staff, FL-19 Devices (RA §14; R2)

- Staff: owners read-only + «تواصل مع FOX DROP»; add cashier (name ≤ 80, phone any country, `phone_taken`); remove «…سيُسجَّل خروجه من كل أجهزته فوراً.»; `last_owner` → K.
- Devices: name, user, ringing, last seen, device check; rename; sign out; poll 30 s. Windows pairing code once, `too_many` countdown. Browsers with «هذا المتصفح»; signing it out = FL-02. Gone → K.

### FL-20 Support (RA §15)

Contact · report (App. C row 4 type, order searched over history, note, photo ≤ 8 MB) → «T-{n}» · «بلاغاتي» re-read on focus · FAQ.

### FL-21 Terminated (RA §5.5; D-6)

Sign-in → OP-37 «انتهى التعاقد مع مطعمك — يمكنك الاطلاع على حسابك فقط»; nav «الحساب» + contact. Read, PDF, Excel, contact, «لدي استفسار». Other paths → explanation + «الحساب».

### FL-22 Platform states, FL-23 Network (RA §4.7, §4.10, §5.5; Pr5)

- Banners 2–6 above; when suspended, menu, money, history and support still work; test orders are excluded from money.
- Offline → banner 1, data kept with «آخر تحديث {الوقت}», commands disabled «يحتاج اتصالاً», no queued writes. A sent command stays Q, retries under its key → S or X. Channel down → poll 30 s. Back → re-read all.

## State tables

**Portal defaults:** L skeleton after 1 s · R content kept + «يتحدّث…» · P section retry · O banner 1, «آخر تحديث», commands disabled · Q «جارٍ الإرسال…» · X inline retry, input kept · XF full page + reload + contact · V under the field · D-role OP-40 «هذه الميزة متاحة في تطبيق المطعم» · K re-read + one sentence · T FL-02 · S inline 5 s. Client bugs (400, 422, idempotency) → X + Sentry; 429 → X with 30 s wait; `cross_origin` → XF. n/a: D-os.

| Screen   | Codes and domain states                                                                                                                                                                                            |
| -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| OP-01/02 | C phone, code, ops code · T OP-41 · V phone, `wrong_code` · rate countdowns · D-role `not_registered`, draft, `owner_only` · X · S                                                                                 |
| OP-03–05 | L nav skeleton, no money-only flash · P banner hidden, pill «—» + retry · O · popover chips, busy, resume; held → reason                                                                                           |
| OP-06    | L · E0/E2 per column; closed «يفتح {…}» · late new + auto-cancel countdown · prep late · captain waiting on top · pickup request · captain tracks + ETA · badges · cancelled awaiting ack · emergency stop · terms |
| OP-07/08 | C · not found · 8 statuses · 6 outcomes with money · test «لا عمولة» · owner money null hidden · live K · OP-08 Q, S, V                                                                                            |
| OP-09–20 | E0 · E1 + «مسح الفلاتر» replacing the table · V period · P retry row · R on focus · dd/mm/yyyy · comparison arrows                                                                                                 |
| OP-10–12 | open, busy mode, busy limit, paused by me, by ops, auto, closed, holiday, suspended · Q · K per cause · V · OP-11 effect + confirm                                                                                 |
| OP-13–18 | E0 + contact · E1 · rows available, off, hidden, window, pending · Q per row · V per code · K decided or gone · admin mark · bulk                                                                                  |
| OP-21–26 | L balance first · owed, «لك», settled · E0 per tab · R focus + 60 s · statement unpaid, partly, paid · exceptions · overdue · receipt in or out per currency · not found · OP-26 V, Q, S                           |
| OP-27    | idle · Q · pending · ready · expired · gave up · V · XF · O                                                                                                                                                        |
| OP-28–32 | owners, cashiers · devices, browsers · E0 «اربط جهاز الكاشير ليستقبل الطلبات» · V · K gone · pairing countdown · P apart · poll                                                                                    |
| OP-33    | currencies (base fixed) · admin-set + «طلب تعديل» · restaurant info · E · V · P apart                                                                                                                              |
| OP-34/35 | E0 · P types, list · V · K order gone · 5 ticket states · contact numbers missing → «أرقام الدعم غير متاحة الآن»                                                                                                   |
| OP-36–42 | terms C, Q, K, S · terminated, other path explained · maintenance auto-check 60 s · not found + «العودة إلى الطلبات» · OP-40–42 C                                                                                  |

## Coverage

| Part                           | ✅  | ⚠   | ❌  |
| ------------------------------ | --- | --- | --- |
| Spec sections (39)             | 31  | 8   | 0   |
| Order states and timers (20)   | 18  | 2   | 0   |
| Error code classes (13)        | 11  | 2   | 0   |
| Realtime and owner events (19) | 18  | 1   | 0   |
| Total (91)                     | 78  | 13  | 0   |

Each ⚠ closes with a follow-up: RA §5.5 flags and terminated access (3), timeline steps (2), problem route (2), RA §11, §12, §14.3, §16, §8.2 badge, §18 events.

## Build gaps

Beyond the screen map notes:

- Restaurant name placeholder in the header; one page title.
- No pending state or retry anywhere (RA §4.7); menu and status refusals collapse into one message.
- History stale until re-searched; wording «جديد» → «جديدة», «خصم يتحمله المطعم» → «خصم يموّله المطعم»; money formatting backlog.

## Decisions (owner, 2026-12-02)

- D-1: 10 RA §6.1 screens in four sidebar groups; money and team as tabs; land on «الطلبات» or the asked page; no home dashboard.
- D-2: phone bottom bar «الطلبات · الحساب · القائمة · المزيد»; status via the pill.
- D-3: no notifications in the portal in V1; amend RA §16's "owners".
- D-4: order-problem route opened to the portal.
- D-5: cancelled-awaiting-ack read-only until acknowledged; delivered leaves at once.
- D-6: terminated owner reads, prints, exports, contacts and sends «لدي استفسار».
- D-7: maintenance is a banner; pages readable, commands disabled.
- D-8: inquiry tickets reference the entry or statement.
- D-9: apps' sign-in steps; confirm only «حتى أعيد الفتح» and holiday; global no-receiving-device banner; new-version banner; web offline wording.

## Follow-ups

- Spec edits for the decisions: RA §16 (D-3); RA §6.2, §17 (D-1, D-2); RA §8.11, §17 (D-5); RA §4.10 (D-7); RA §5.5 (D-6); RA §6.3, App. B, §21 item 6 (D-9).
- Server, auth and exports: sign-in, exports and tickets for terminated restaurants (D-6).
- RA §12.5: labels for unlabelled debits (cash question, fee lowered after pickup, outcome reversals).
- RA §8.2: badge for an edit awaiting acknowledgement.
- Server, orders: problem route for portal sessions (D-4); timeline steps for ready, captain arrived, pickup requested and confirmed (RA §8.9).
- Server, support: entry or statement reference on restaurant tickets, shown to admins (D-8).
- Server, restaurants: suspended reason, test and no-device flags (RA §5.5); restaurant info and contract read (RA §14.3).
- Server, ledger: account, statement, receipt events on the restaurant channel (RA §18).
- Server, reports: busy and limit minutes (RA §11).

## Sources

- Research (accessed 2026-12-02): [Uber Eats Manager](https://merchants.ubereats.com/gb/en/resources/learning-center/uber-eats-manager/) (n.d.); [DoorDash statements](https://merchants.doordash.com/en-us/learning-center/payout-and-monthly-statement) (n.d.); [Deliveroo invoices](https://help.deliveroo.com/en/articles/2037435-invoices-and-payments) (2026-02-27); [Deliveroo refunds](https://help.deliveroo.com/en/articles/3293887-managing-refunds) (2025-11-12); [Uber Eats auto-pause](https://www.uber.com/au/en/blog/automatic-pausing-for-merchants) (2024-03-06); [WCAG 2.2.1](https://www.w3.org/WAI/WCAG22/Understanding/timing-adjustable.html); [Stream connection status](https://getstream.io/chat/docs/sdk/react/v15/features/app-experience/connection-status/); [Carbon empty states](https://carbondesignsystem.com/patterns/empty-states-pattern/); [Carbon loading](https://carbondesignsystem.com/patterns/loading-pattern/); [NN/g response times](https://www.nngroup.com/articles/response-times-3-important-limits/) (2014); [Android deep links](https://developer.android.com/guide/navigation/design/deep-link).
- Specs: RA §2, §4–§18, §21, §22, App. A–C; AP §8.4–§8.7; architecture §10.
