# Phase 3: Restaurant app flows

Approved by the owner on 2026-12-02. Shared rules (state codes, tags, marks, rules for every surface) in [`03-flows.md`](03-flows.md); sources at the end.

Surface: `apps/merchant`, Flutter on Android phones, Android tablets and Windows; shared counter devices. Roles: **MO** owner, **MC** cashier. Spec § is RA unless prefixed. The owner web portal is in [`03-flows-owner-portal.md`](03-flows-owner-portal.md).

## Screen map

| ID     | Screen                   | Spec §      | Status     | Note                |
| ------ | ------------------------ | ----------- | ---------- | ------------------- |
| RA-00  | Shell                    | §6.2        | missing    | Flat routes today   |
| RA-00a | Top bar                  | §6.2        | differs    | App name, no dot    |
| RA-00b | Bottom nav (< 840 dp)    | §6.2        | missing    |                     |
| RA-00c | Rail (≥ 840 dp, Windows) | §6.2        | missing    | D-7                 |
| RA-00d | «المزيد» list            | §6.1–6.2    | missing    | Role-filtered       |
| RA-00e | Banner zone              | §6.3        | differs    | G-4                 |
| RA-00f | Ring prompt layer        | §4.4, §8.3  | differs    | G-3, D-3            |
| RA-00g | Notice host              | §4.7, §16   | differs    | G-4                 |
| RA-00h | Ringing-off strip (MO)   | §4.4        | missing    | D-1                 |
| RA-01  | Starting                 | —           | built-only |                     |
| RA-02  | Sign-in: phone           | §5.2.1      | missing    | G-1                 |
| RA-03  | Sign-in: code            | §5.2.2–4    | missing    | G-1                 |
| RA-04  | Sign-in refusals         | §5.2.3–4    | missing    | G-1                 |
| RA-05  | Windows pairing          | arch §8.3.3 | built-only |                     |
| RA-06  | Name this device         | §5.2.5.1    | built      | Q-3                 |
| RA-07  | Device check             | §4.5        | differs    | No screenshots      |
| RA-08  | Terms (MO)               | §4.10       | built      |                     |
| RA-09  | Blocking screen          | §4.2, §4.10 | built      |                     |
| RA-10  | Signed-out notice        | §5.3        | missing    |                     |
| RA-11  | Terminated owner shell   | §5.5        | missing    |                     |
| RA-20  | Orders board             | §8.1–8.2    | built      |                     |
| RA-21  | Order card               | §8.2        | differs    | Secondary actions   |
| RA-22  | Order detail             | §8.4        | differs    | G-6                 |
| RA-23  | New-order prompt         | §8.3, §8.5  | differs    | G-3                 |
| RA-24  | Reject sheet             | §8.6        | built      |                     |
| RA-25  | Pickup prompt            | §8.10       | differs    | No photo            |
| RA-26  | Pickup dispute sheet     | §8.10       | built      |                     |
| RA-27  | Edit prompt              | §8.13       | differs    | No MO net           |
| RA-28  | Cancel prompt            | §8.14       | built      |                     |
| RA-29  | Item-unavailable report  | §8.12       | built      |                     |
| RA-30  | Order problem sheet      | §8.19       | built      |                     |
| RA-31  | Call captain             | §8.9        | built      |                     |
| RA-32  | History                  | §8.18       | built      |                     |
| RA-33  | History detail           | §8.18       | built      |                     |
| RA-40  | Status sheet             | §7.2        | differs    | No call when locked |
| RA-41  | Status and hours         | §10         | differs    | Dates, «طلب تعديل»  |
| RA-50  | Menu                     | §9          | built      |                     |
| RA-51  | Availability-off sheet   | §9.3        | built      |                     |
| RA-52  | Price dialog (MO)        | §9.4        | built      |                     |
| RA-53  | Category window (MO)     | §9.1        | built      |                     |
| RA-54  | Change requests (MO)     | §9.2, §9.5  | built      |                     |
| RA-55  | Quick edit               | §9.6        | built      |                     |
| RA-56  | Bulk price (MO)          | §9.4        | built      |                     |
| RA-57  | Price log (MO)           | §9.4        | built      |                     |
| RA-58  | Customer preview (MO)    | §9.7        | built      |                     |
| RA-60  | Reports (MO)             | §11         | built      | Portal line         |
| RA-61  | Daily summary (MO)       | §11         | built      |                     |
| RA-62  | Account (MO)             | §12.2–12.6  | differs    | No «لدي استفسار»    |
| RA-63  | Statements (MO)          | §12.3       | built      | Portal line         |
| RA-64  | Receipts (MO)            | §12.4       | built      |                     |
| RA-65  | Ratings (MO)             | §13         | built      |                     |
| RA-70  | Staff and devices (MO)   | §14.1–14.2  | missing    | G-7                 |
| RA-71  | Add cashier              | §14.1       | missing    |                     |
| RA-72  | Remove cashier           | §14.1       | missing    |                     |
| RA-73  | Devices                  | §14.2, §4.6 | differs    | Under Settings      |
| RA-74  | Settings                 | §14.3       | differs    | No restaurant info  |
| RA-75  | This device              | §14.3       | differs    | Four rows missing   |
| RA-76  | Sign-out confirm         | §14.3       | missing    |                     |
| RA-80  | Support                  | §15         | built      |                     |
| RA-81  | Report a problem         | §15         | built      |                     |
| RA-82  | Ticket detail            | §15         | missing    |                     |
| RA-83  | «لدي استفسار» (MO)       | §12.2       | missing    |                     |
| RA-B1  | No connection            | §4.7        | built      |                     |
| RA-B2  | Emergency stop           | §8.17       | differs    | Four screens        |
| RA-B3  | Suspended / paused       | §5.5, §7    | differs    | No suspended        |
| RA-B9  | Unanswered today         | §8.3        | missing    | D-5                 |
| RA-B4  | Device check failed      | §4.5        | differs    | G-4                 |
| RA-B5  | Test mode                | §5.5        | missing    | G-10                |
| RA-B6  | Busy                     | §7.3–7.4    | built      |                     |
| RA-B7  | Settlement overdue (MO)  | §12.6       | built      |                     |
| RA-B10 | Terms pending (MO)       | —           | built-only |                     |
| RA-B8  | Update available         | §4.2        | differs    | Above B1 today      |
| RA-B11 | No receiving device      | §14.2       | built      | In RA-73            |
| RA-90  | Foreground notification  | §4.3        | built      |                     |
| RA-91  | OS ring                  | §4.4, §21.4 | built      | D-2                 |
| RA-92  | Windows tray and alerts  | §4.3        | built      |                     |
| RA-93  | Notification permission  | §4.5        | built      |                     |
| RA-94  | Not found                | —           | built-only |                     |

78 entries: built 36, differs 20, missing 18, built-only 4.

```mermaid
flowchart TD
  start[RA-01] -->|no session| p[RA-02 Phone]
  start -->|session| gate{Platform gate}
  p --> c[RA-03 Code]
  p -->|refused| r[RA-04]
  p -->|Windows key refused| pair[RA-05] --> p
  c --> named{Named?}
  gate -->|maintenance / update| b[RA-09]
  gate --> named
  named -->|no| n[RA-06] --> k[RA-07 once per install]
  named -->|yes| shell
  k --> t{MO terms pending?}
  t -->|yes| terms[RA-08] --> shell
  t -->|no| shell
  shell[RA-00 Shell] --> o[RA-20 Orders] & m[RA-50 Menu] & s[RA-41 Status] & more[RA-00d More]
  more --> h[RA-32] & rep[RA-60 MO] & acc[RA-62 MO] & rat[RA-65 MO] & st[RA-70 MO] & set[RA-74] & sup[RA-80]
  ring((RA-00f ring layer)) -.over every shell screen.-> shell
  shell -.session ended.-> out[RA-10] --> p
  shell -.terminated MO.-> money[RA-11]
```

```mermaid
flowchart LR
  board[RA-20] -->|tap| det[RA-22]
  board -->|main button| cmd[[accept default / ready / confirm pickup]]
  ring((RA-23)) -->|accept| cmd
  ring -->|reject| rej[RA-24]
  pick((RA-25)) -->|confirm / incomplete| cmd
  pick -->|wrong amount| disp[RA-26]
  edit((RA-27)) & canc((RA-28)) -->|acknowledge| cmd
  det --> RA-29 & RA-30 & RA-31
  det -->|10 min after pickup| disp
  det -->|need more time| dial[Dialer: ops]
  hist[RA-32] --> RA-33
```

Other paths: pill (any screen) → RA-40. RA-41 (MO) read-only admin fields → «طلب تعديل» → RA-81 prefilled. RA-50 → RA-51…54, actions → RA-55…58. RA-62 → RA-63, RA-64; any entry or statement → RA-83; RA-60 → RA-61. RA-70 → RA-71, RA-72, RA-73. RA-74 → RA-75 → RA-07, RA-76. «الدعم» → RA-80 → RA-81, RA-82.

## Navigation

- **Root:** no session → RA-02; blocked → RA-09; unnamed → RA-06; else the shell. A signed-out cause shows RA-10 once, then RA-02 with the number kept (I).
- **Frame:** top bar, banners, body; bottom nav on phones, rail at ≥ 840 dp and on Windows at any width.
- **Destinations:** «الطلبات» · «القائمة» · «الحالة» · «المزيد» for both roles, the same four on the rail (D-7).
- **«المزيد»:** MO «السجل», «التقارير», «الحساب», «التقييمات», «الموظفون والأجهزة», «الإعدادات», «الدعم»; MC «السجل», «الإعدادات» (this device), «الدعم» (§6.1).
- **«الحالة»:** MO RA-41 whole; MC the status block + today's hours read-only (I).
- **Board width:** ≥ 1024 dp columns; < 1024 dp tabs; 840–1023 dp rail + tabs; Windows window at least about 600 × 500 dp (I).
- **Stacks and back:** one stack per destination; reselecting pops to root; Android back pops, at a root goes to «الطلبات», at «الطلبات» goes to the background, never exits (I). On a ring, back is disabled (§8.3).
- **Windows close:** to the tray; quitting confirms that receiving stops (§4.3).
- **Modals:** sheets for quick choices, dialogs for one value or a confirm, full screens for forms (I).
- **Role:** hidden for MC; an owner route reached → D-role «هذه الصفحة للمالكين فقط» + «العودة إلى الطلبات» (I).
- **Terms (MO):** «الطلبات» works; other destinations open RA-08 first (§4.10). **Terminated (MO):** RA-11, «الحساب» only, read-only, no ring (§5.5).
- **Keep screen on:** option, on for tablets, off for phones (§6.2). **Sign-out:** only in «هذا الجهاز», through RA-76 (D-7).
- **Top bar:** restaurant name on one line; status pill with icon (tap → RA-40, «…» before the first read); dot labelled «متصل» / «غير متصل»; «الدعم» with text.

**Interrupts, top first.**

1. RA-09 (maintenance over update) or RA-10 replace the app. Rings for active orders still show over maintenance (Q-4).
2. Ring layer RA-00f (new order, pickup, items-adding edit, cancel after acceptance) over every screen (rule 2): oldest first, «1 من {n}», only the oldest answerable, one sound loop (D-3). On an owner device with ringing off: RA-00h, a silent strip «طلب جديد #{رقم} — يرن على أجهزة الاستقبال» + «عرض», pickup too (D-1).
3. Conflict notice. 4. Chime + notice in RA-00g, never over a ring sound. 5. Banners.

**Banner priority:** B1 › B2 › B3 › B9 (D-5) › B4 › B5 › B6 › B7 › B10 › B8; only B8 dismissible per run; B11 in RA-73 only. RA-07 and RA-08 sit over the shell, so rings cover them; RA-06 receives nothing (Q-3).

**Push landing** (back stack as if entered from the app; an order that left the board lands on RA-33 with K).

| Push                                | Lands on                | Back stack     |
| ----------------------------------- | ----------------------- | -------------- |
| #1, #13, #16, #18                   | Ring over RA-20 «جديدة» | Orders         |
| #2, #4–6, #8–12, #14, #15, #17, #37 | RA-22                   | Orders         |
| #19 (MO)                            | RA-33 + outcome         | More › History |
| #3, #23–25                          | RA-40 over RA-20        | Orders         |
| #21, #22 (MO)                       | RA-50 at the item       | Menu           |
| #27 (MO)                            | RA-73                   | More › RA-70   |
| #29                                 | RA-82                   | More › Support |
| #30, #31 (MO)                       | RA-63 / RA-64 detail    | More › Account |
| #32, #33 (MO)                       | RA-62                   | More           |

A push before the gate passes waits, then lands; an owner target on a cashier device lands on RA-20.

## Flows

### FL-01 Sign-in and activation (R2, C8; F3; Pr5, Pr6)

```mermaid
flowchart TD
  A[RA-02] -->|send code| B{server}
  B -->|sent| C[RA-03: 5 min, resend 60 s, 5 attempts]
  B -->|not registered / draft / terminated cashier| R[RA-04 + call / WhatsApp team]
  B -->|unavailable 503| O[RA-03 ops-code mode + call ops]
  B -->|app_check_failed, Windows| P[RA-05] --> A
  B -->|limits, not_on_whatsapp| A
  C -->|wrong_code| C
  C -->|expired / attempts used| A
  C -->|ok| N[RA-06] --> K[RA-07] --> T{MO terms?}
  O -->|ops code ok| N
  T -->|yes| TS[RA-08] --> S[RA-20]
  T -->|no| S
```

1. RA-02: any country's mobile (CU U3); Android sends App Check, Windows signs with its paired key. A terminated owner continues to RA-11.
2. Windows first run: the owner's 8-digit code from RA-73 (10 min, once). Android: notification permission once, with a reason (rule 7).
3. RA-06: name ≤ 60, hint «كاشير 1»; the device rings only once named (Q-3).
4. RA-07 opens once per install, skippable, and asks for the full-screen permission (D-2); B4 stays while a check fails. A restaurant activates only with one passing device (AP §9.6.3).
5. Shell: receiving service starts, push token registered, this account's queued commands resent, another account's dropped.

### FL-02 Session end (R2; Pr5)

- User: RA-75 → RA-76 «تسجيل الخروج يوقف استقبال الطلبات على هذا الجهاز.» + an unsent-commands line + «لا يوجد جهاز آخر يستقبل الطلبات الآن» when it is the last (D-7).
- Owner signs it out in RA-73: 401 or socket 4501 → RA-10 «سجّل مالك المطعم خروج هذا الجهاز».
- Cashier removed: RA-10 «لم يعد هذا الرقم مسجّلاً في المطعم». Admin forced (AP §9.6.4): RA-10 «سجّلت FOX DROP خروج أجهزة المطعم…».
- Restaurant terminated: MC RA-10 → RA-04; MO RA-11.

### FL-03 Is this device receiving? (R2; F3; Pr1, Pr5)

1. Open: gate, session, then the full fetch before the board (§4.3); checks re-read, a fail → B4 → RA-07.
2. Connection lost: dot red, B1 on every screen, chime after 30 s, board age, poll every 30 s.
3. Server: no heartbeat 60 s → not receiving; open with none for 5 min → push #27 + ops warning; B11.
4. An owner device with ringing off is not receiving: RA-75 says «هذا الجهاز لا يرن — لا يُحسب جهاز استقبال».

### FL-04 New order → accept (R1, R2, T; F3; Pr1–Pr3)

```mermaid
sequenceDiagram
  participant S as Server
  participant D1 as Cashier on Menu
  participant D2 as Tablet on board
  participant C as Customer
  S->>D1: cue / push #1 (ring)
  S->>D2: cue
  Note over D1,D2: refetch; alarm loop; prompt over current screen
  D1->>S: accept 20 min (key), «جارٍ الإرسال…»
  S-->>D1: accepted
  S->>D2: prompt closes, «قُبل الطلب من جهاز كاشير 1»
  C-->>C: «المطعم يحضّر طلبك» + time
```

1. `placed` → every receiving device rings (Android alarm stream, full-screen intent or a heads-up re-posted while ringing; Windows front, flash, toast); the phone tab jumps to «جديدة».
2. RA-23: items, options, notes; the items value the captain pays in cash + equivalents; auto-cancel countdown; chips 10/15/20/30/45, ± 5 within 5–90, default preselected (+ busy minutes); «قبول — {د} د», «رفض». MO adds commission, funded discount, net. Never the fee or the customer total.
3. The card's accept button takes the default in one tap.
4. Accept queues (rule 4); card → «قيد التحضير»; rings stop everywhere.
5. 3 min: card red, late count in the header, the prompt warns ops will call; ops critical alert (O1).
6. 409: accepted on another device (named) or by ops (chime #5); cancelled or rejected first; other change.
7. Deadline + 3 s with no event → refetch. Owner ringing off → RA-00h.

### FL-05 No answer → auto-cancel → auto-pause (R1; F3)

1. 7 min → server cancels; chime #2 with today's count of the limit.
2. B9 shows today's unanswered count until 06:00, red when one is left (D-5).
3. Third → auto-pause: chime #3, pill «أُوقف تلقائياً», B3, RA-40 locked + call ops; only ops resume; holds across periods.
4. Customer: apology + similar restaurants. Customer cancelled first: chime #4, not counted.

### FL-06 Reject (R6; F4; Pr3)

1. RA-24 reasons from Content, no free text; the ring sounds until confirmed.
2. «صنف غير متوفر»: ≥ 1 item, «حتى الغد» (default) / «حتى أعيده», off at once.
3. «المطعم مغلق»: pauses «حتى أعيد الفتح»; hidden when ops locked.
4. «ضغط طلبات»: reject only / busy +10 / +20 / pause 30 min.
5. Confirm → `rejected`. Customer: reason, similar restaurants, order without the items. Unknown reason → Content re-read.

### FL-07 Preparing → late → ready (R3; F6)

1. Countdown, least time first; main «الطلب جاهز».
2. Late: red minutes late; chime #11 every 5 min, also a push (Q-6); ops at +10.
3. «الطلب جاهز», no undo, with a why-help link → «جاهزة» (+ «بانتظار كابتن»).
4. Need more time on card and detail → dialer to ops; no self-extension.
5. Ops change the time: chime #12, late chime restarts. Never pressed: recorded at pickup as not pressed.

### FL-08 Captain (R3, K1; F5, F8)

- None, searching, offered: «بانتظار كابتن»; no captain at 5 / 15 min is for ops only.
- Assigned: name, minutes to arrive, photo, vehicle; silent.
- At the restaurant: waiting minutes, top of «جاهزة», chime #9; ≥ 10 min red, chime #10, also a push (Q-6).
- Reassigned: chime #8 with the new name. Pickup pending: FL-09. After pickup: name + time since pickup.
- Call from assignment to the end, logged.

### FL-09 Pickup confirmation, 60 s (R4; F9; Pr1, Pr2, Pr5)

```mermaid
flowchart TD
  K[Captain pays, taps «دفعت للمطعم واستلمت الطلب»] --> R[All devices ring RA-25]
  R -->|confirm| C[picked_up in one step]
  R -->|60 s| A[auto-confirm]
  R -->|wrong amount| D[RA-26] --> DR[request rejected; ops critical; captain completes] --> K
  R -->|incomplete| I[request rejected; FL-11 may follow]
  R -->|other device / ops| X[closes, says who]
  R -->|ops cancelled| CN[RA-28]
```

1. Opens only when accepted or ready, captain at the restaurant, no open item report, no unacknowledged items-adding edit. While open: item report hidden; ops cannot edit or reassign.
2. RA-25: the captain's name says he paid {amount} and took the order; photo, payment lines («5 $ + 195 ₺») + base equivalent, countdown; «تأكيد الاستلام», «المبلغ غير صحيح», link «الطلب غير مكتمل».
3. Free redelivery: «إعادة توصيل مجانية — لا دفع عند الاستلام», confirm only (Q-8).
4. Confirm → `custody.pay_merchant` + `picked_up` together. 60 s → auto-confirm (R4: tap vs auto).
5. Dispute: one field per currency, prefilled; the captain sees the restaurant's amount; the new request rings again.
6. Offline: auto-confirm still happens; a late «المبلغ غير صحيح» becomes a post-pickup ticket: «سُجّل اعتراضك بعد التأكيد التلقائي كبلاغ عاجل».

### FL-10 After pickup (R4, T; F9, F15; Pr2)

1. «مع الكابتن» card: time since pickup, «المبلغ غير صحيح» for 10 min, call. Dispute → urgent ticket; a second → «سبق الإبلاغ…»; a resolution may post a correction in RA-62.
2. Delivered: silent; stays marked «تم التسليم» until the window ends, then history (D-4).
3. Failed or money outcome: MO silent #19 + Saturday effect → RA-33; MC nothing.
4. Post-delivery ticket against the restaurant: RA-62 exception with order and decider; RA-83.

### FL-11 Item unavailable after acceptance (R6; F7)

1. RA-22 item-out action (no pickup request, no open report) → RA-29: items, until, optional note.
2. Badge «بانتظار العمليات»; pickup blocked; items off; keep preparing.
3. Ends by ops edit (FL-12), cancel (FL-13), ops close (chime #37) or the restaurant's withdrawal.
4. Customer banner; captain waits for the edit; ops critical. 409: pickup open, report open, order closed.

### FL-12 Edits by operations (F7; Pr2)

1. Items added before pickup: ring until «اطلعت على التعديل»: added, removed, changed, new items value, MO new net; blocks pickup; ops alert at 3 min; `ready` → back to preparing «+{د} د».
2. Other edits: chime #17, inline RA-27, no block.
3. After pickup, restaurant responsible: #19 → RA-33; RA-62 exception. Detail marks «أضافته العمليات», struck «حذفته العمليات».

### FL-13 Cancellation and ops decisions (F3, F7)

- Ops cancel after acceptance: RA-28 rings with the reason + «حسناً» (any device ends it); MO credit when decided.
- Ops cancel during a pickup request: the request is voided, RA-25 → RA-28.
- Cash question «لم يُعِد»: MO debit line (label open, G-11).
- Customer cancels `placed`: prompt closes, chime #4.
- Ops accept or reject on behalf: the ring stops; chime #5 + badge, or chime #6 with the reason.

### FL-14 Status (R1; F3; Pr3, Pr6)

1. Pill → RA-40: state, time left, next change.
2. Pause 15 / 30 / 60 min / «حتى أعيد الفتح», no reason; resume own pause. Busy +10 / +20; hourly chime #25; ends at period end or by ops (#23).
3. Limit: «مشغول», B6, clears itself. Locked (ops, auto): disabled + reason + call ops. Suspended: «معلّق», B3; active orders, menu, money and support work.
4. Holiday (MO): dates + message ≤ 100. Closed by schedule: «المطعم ليس مفتوحاً الآن».
5. Commands queue and retry with «جارٍ الإرسال…» like order commands (D-7).

### FL-15 Unstable internet (C8, R1, R4; Pr5)

Rule 4 applies to every order and status command (one per order in the queue, 24 h key, retries 1–15 s with jitter; the card shows the queued state after a restart). Value setters (availability, price, hours, ringing) are sent once and disabled offline «يحتاج اتصالاً». Reconnect: full refetch first; stale prompts close; the notice host summarises what changed.

### FL-16 Platform gates (T; Pr1)

- Emergency stop: B2 on every screen, chime at start and end; active orders continue.
- Forced update: RA-09; Windows self-updates only with no ring, prompt or active order. Maintenance: RA-09 first, active-order rings over it (Q-4).
- Terms (MO): RA-08 once per version; B10; `terms_outdated` reloads.

### FL-17 Menu (R6; Pr3)

Availability (both roles): off → «حتى الغد» / «حتى أعيده»; category off fades items; synced by realtime. MO: price with parity reminder, bulk with before/after, hide, reorder, window, review requests (withdraw), quick edit, preview. Admin price change: chime #21 + RA-57 entry; request decided: silent #22 → RA-50.

### FL-18 Owner money (R5; F15, F17; Pr2)

1. RA-62: balance owed / owed to you / zero; settlement date; commission and its scheduled change; today's pickups; week by day; exceptions with order, reason, decider; «لدي استفسار» on any entry.
2. Saturday 06:00 → statement (#30 when owing) → RA-63 «غير مسدّد» / «مسدّد جزئياً» / «مسدّد», share as image.
3. Payment recorded → receipt (#31) → RA-64. Overdue +2 days: B7 + #32, no pause (§21.1). MC never sees money.

### FL-19 Support (F15; Pr6)

RA-80: call ops, WhatsApp (hidden without a number), report, «بلاغاتي» (MO all, MC own), FAQ. RA-81: type, subject for «طلب تعديل بيانات», optional order, note, one photo → «استلمنا بلاغك T-{رقم}…». From an order: RA-30 call / WhatsApp / quick reasons.

### FL-20 Staff and devices, MO (R2)

1. RA-70: staff with role, devices, last active; owners read-only, changed through FOX DROP.
2. RA-71 name + phone; `phone_taken` «هذا الرقم مسجّل في مطعم آخر». RA-72 warns all their devices sign out at once.
3. RA-73: device, user, platform, version, ringing, connected / last seen, last check, portal sessions; rename; sign out (not this device); «ربط كمبيوتر بويندوز» → 8-digit code with a 10-min countdown; B11.

### FL-21 Windows lifecycle (R2)

Starts with Windows; close → tray; quit confirms; single instance; ring → front, flash, toast; no push, so the quit confirm is the only guard.

### FL-22 History, reports, ratings (R3, R6)

RA-32: MO presets (today + 7 days by default, up to 1 year); MC fixed window, items value only; filter, search, «عرض المزيد». RA-60: today, yesterday, 7, 30 days, vs previous; RA-61 share. RA-60 and RA-63 carry «للتصدير إلى Excel أو PDF استخدم بوابة المطعم» (D-7). RA-65: average, distribution, star filter; no replies, no customer identity.

## State tables

Only cells that differ from the default patterns in 03-flows.md; "n/a" lists the codes that do not apply.

**RA-00 Shell.** L: name, pill «…». C: name, pill, green dot, banners. O: red dot, B1 first, cached screens with age. Banners > 2: «+{n}» sheet. D-role: owner destinations absent. Terms pending: B10, gated. T: RA-10; the account's queue kept 24 h. Terminated: RA-11. n/a: E, P, V, X.

**RA-01–RA-04, RA-10 Sign-in.** L: spinner after 1 s. C: «سوريا +963» first, send disabled until valid, number kept on every return. V: `not_on_whatsapp`, invalid number. Q: ≤ 10 s. X: `resend_wait` → RA-03; `hourly_limit`, `ip_limit` wait in minutes; `daily_limit` tomorrow + call ops. XF: RA-04; no channel → ops-code mode + call ops. D-os: Windows `app_check_failed` → RA-05. Code C: sent-to-WhatsApp line with the number, 6 boxes, auto-submit, resend countdown, a not-arrived hint at 15 s. Code V/X: `wrong_code` attempts left; `code_expired`, `attempts_used` → RA-02. O: send disabled. T: RA-10 reason above the field. n/a: E, P, K, D-role.

**RA-05, RA-06, RA-08, RA-09.** RA-05: field + where the owner finds the code; Q «جارٍ الربط…»; V `invalid_code`, `invalid_key`; X `too_many` wait; XF `other_restaurant`. RA-06: V `invalid_device`; no ring while unnamed. RA-08: K `terms_outdated` reloads; MC never. RA-09: maintenance message + return time, clears itself, active-order rings over it; update button hidden without a link.

**RA-07 Device check.** C: eight rows (Android 1–5, 7, 8; Windows 1, 3, 5, 6, 7, 8), pass / fail / n/a, brand screenshots, fix per row. D-os: notifications off; battery optimisation; auto-start «فعّلته»; full-screen denied → request it, else «سيظهر الطلب كإشعار مع رنين بدل الشاشة الكاملة» (D-2); alarm < 70% or DND; Windows toasts, startup, mute, sleep. Test ring: «سمعت الصوت» / «لم أسمع». O: check 8 fails + retry. S: verdict; B4 clears or stays. A real ring covers it and stops the test. n/a: E, P, K, D-role.

**RA-20 Board, RA-21 card.** C: «جديدة» «قيد التحضير» «جاهزة» «مع الكابتن» with counts and late counts. E2: «لا توجد طلبات الآن» per column. O: last fetch + age; buttons still queue. X: no cache → load error + retry. Domain: late new or late prep (red); captain waiting (top of «جاهزة»); pickup open (confirm); item report (badge); edit (inline RA-27); test «طلب تجريبي»; ops-accepted «قبلته العمليات»; redelivery (Q-8 text); delivered «تم التسليم» with dispute while open (D-4); stop, suspended, paused: banners, active orders work. Card: number + age, item count + first items, captain line, timer, badges, one main button; secondary call, dispute, need more time. n/a: P, V, D-role, D-os.

**RA-23 New order, RA-24 reject.** Stacked: «1 من {n}», chooser kept. Q: the ring continues until the server answers. O: stays, server countdown, accept queues. K, auto-cancel, customer cancel: closes with a notice or chime #2 / #4. Ringing off: RA-00h. Reject: confirm enabled when complete; V `unknown_reason`, `invalid_rejection`, `reason_note_*` → Content re-read, sheet stays. n/a: L, E, P, X, D-role, D-os.

**RA-25 Pickup, RA-26 dispute.** O: countdown runs, «إن لم يصل ردّك يُؤكَّد تلقائياً». K: another device answered (says who and what), auto-confirmed, ops confirmed (chime #15), cancel → RA-28, late dispute → ticket notice. Redelivery: confirm only. Dispute V: `invalid_lines`, `currency_not_accepted`, `amount_mismatch`; K: `pickup_already_disputed`, `incomplete`. Window closed: button gone. n/a: L, E, P, X, D-role, D-os.

**RA-27 Edit, RA-28 Cancel.** Items added → ring layer, else inline; cancel always rings. K: 409 closes silently. The server keeps a cancel prompt 24 h at most. n/a: L, E, P, V, X, D-role, D-os.

**RA-22 Detail (RA-33 read-only).** L: from the board cache. C: header with badges; customer first name + neighbourhood and notes, never phone or address; items with ops marks; money (all: items value + equivalents; MO: commission paid Saturday, funded discount, net; test: no commission); captain block + call; timeline (who accepted on which device or ops, ready, arrived, pickup requested, confirmed by whom or auto, ended, edits, cancels, calls). Main action by status: prompt; «الطلب جاهز»; confirm; dispute 10 min. Secondary: need more time, item out, problem, ready help. E: off the board → RA-33. X: not found. D-role: MC items value only; `cashier_window` «هذا الطلب خارج فترة السجل المتاحة لك». A ring covers it; opening the detail does not stop the ring.

**RA-29 item report, RA-30 problem, RA-31 call.** V: items required, `invalid_item_report`, note rules. K: pickup open, report open, order closed, `unknown_order`. S: badge / ticket number / call logged. D-os: no WhatsApp → call; no dialer → show the number. n/a: E, P, D-role.

**RA-40, RA-41 Status.** L: pill «…» until the first read. Domain (FL-14): open + next change; busy mode + cancel; limit + count; own pause + end time + resume; locked: disabled + reason + call; closed with opening time; holiday with end; suspended + call ops; «غير مفعّل» built-only, likely unreachable. Q, O: queued and retried (D-7). K: `restaurant_closed`, `paused_by_operations`. RA-41 V: `invalid_schedule`, `invalid_holiday_close`, `invalid_prep_time`, `invalid_max_active_orders`. RA-41 D-role: MC status + today's hours; `owner_only`. RA-41 read-only: minimum order, coverage, commission, settlement day, contract dates + «طلب تعديل». n/a: E, P.

**RA-50–RA-58 Menu.** R: refetch on `menu_changed`. E0: «القائمة فارغة — يُعدّها فريق FOX DROP». E1: quick-edit search. Item states: available; off until tomorrow / until back; off by category, window or group; hidden; new (unseen before approval); pending. O: cached menu, switches disabled. V: `invalid_menu`, `until_needed`, price > 0. K: `request_not_pending`, `already_published`, `not_published`, `price_reaches_zero`, `not_in_base_currency`, `rounding_unit_missing`, `unknown_menu_row` → re-read. X: upload codes re-pick; `too_many_uploads` wait. D-role: MC switches only. D-os: photos denied → gallery. Bulk preview: count may differ.

**RA-60–RA-65 Owner reads.** E0: no orders in the period, empty week, no statements, receipts or ratings. P: busy minutes «غير متاحة بعد»; next-page failure on the button. O: share disabled. X: `no_base_currency`, `rate_missing` → cannot compute, contact ops. D-role: MC hidden. Terminated: RA-62–64 read-only. RA-62: owes / owed / zero; overdue; commission change; exceptions (prepared-food credit, pickup correction, post-delivery problem, cash-question debit, fee lowered after pickup). RA-63, RA-64: paid states, office / field visit, safety note; 404 «غير موجود».

**RA-70–RA-73 Staff and devices.** E0: only owners → invite to add a cashier. V: `invalid_account`, name. K: `phone_taken`; `unknown_account`, `unknown_device`, `no_device` → refresh. S: added, signs in with their number. Devices: this device, signed in/out, ringing/silent, connected / last seen, check result, B11. Pairing: countdown, `too_many`. D-role: MC hidden.

**RA-74–RA-76 Settings.** RA-74 MO: «هذا الجهاز», pickup currencies (base fixed, one save at a time), restaurant info read-only; MC: «هذا الجهاز» only. E: no other city currencies. RA-75 MO: ringing switch + note, keep screen on, sound test, device check + last result, version, sign-out; MC: always rings. RA-76: FL-02 texts.

**RA-80–RA-83 Support.** E0: «لا بلاغات بعد». V: type, `subject_required`, `invalid_subject`, `reason_note_required`, `too_many_photos`. K: Content re-read; `unknown_order`. X: upload retry, photo kept. D-os: camera → gallery. D-role: MC own tickets. Ticket: AP App. C status + resolution.

**RA-90–RA-93 OS.** Receiving: «FOX DROP يستقبل طلباتك». Android 14+ granted: full-screen over the lock screen; not granted: heads-up re-posted while ringing + looping alarm; no overlay permission (D-2). No notification permission: sound only → B4 + check 1. Windows: front, flash, toast; Focus Assist not read.

## Coverage

| Part                             | ✅     | ⚠      | ❌    |
| -------------------------------- | ------ | ------ | ----- |
| RA sections                      | 35     | 17     | 0     |
| Order states, sub-states, timers | 20     | 4      | 0     |
| Error codes                      | 18     | 3      | 0     |
| Push and realtime landing        | 7      | 6      | 2     |
| **Total**                        | **80** | **30** | **2** |

RA sections (⚠):

- §4.3 the service does not own the socket; Focus Assist: app (G-13).
- §4.4 owner ringing off: D-1, then build RA-00h.
- §4.5 brand screenshots: phase 4 content.
- §4.7 status commands not retried: D-7, then build (G-8).
- §4.10 rings while blocked: Q-4.
- §5.1–5.2 sign-in screens and limit texts: build (G-1); D-6.
- §5.3 signed-out texts: D-6.
- §5.5 test flag, suspended banner: server (G-10).
- §6.3 unanswered banner unlisted: D-5 + spec edit.
- §8.1–8.2 and §8.11 delivered placement: D-4 + spec edit.
- §8.9 captain photo, ETA: order DTO (G-6).
- §8.10 late queued dispute: server answer + notice (G-9).
- §12 exception labels: spec + ledger (G-11).
- §16 pushes without target; #10, #11: G-5, Q-6.
- §17 portal pointer: D-7.
- §21 items 2 and 4: field test of push in Azaz; D-2 + Play check.

Order states (⚠): `delivered` (D-4); `failed` and #19 handling (build); redelivery (Q-8); outcome labels (G-11; MC sees nothing by design).

Error codes (⚠): sign-in limit texts, session texts, `phone_taken` text (all D-6).

Push (⚠): #2, #4, #6 open an empty detail (land on RA-33); #8 not built; #3, #23–25 no target (G-5); #19 not handled (build); #21, #22 no target (G-5); #33 no target (G-5).

Push (❌): #10, #11 never sent as push (Q-6, server); account, statement and receipt events not followed (G-12).

### Build gaps

- G-1 No sign-in screens; signed-out devices wait on RA-01.
- G-2 No shell: nav, rail, «المزيد», name, dot.
- G-3, G-4 Ring layer, banners and notices on board/detail only; B2 on four screens; no banner cap.
- G-5 Pushes without target (#3, #21–25, #33); off-board orders open an empty detail.
- G-6 Captain photo, ETA, timeline, ops marks, discount, equivalents, preset notes, MO new net.
- G-7 Staff screen deleted; devices under Settings.
- G-8 Status commands sent once.
- G-9 A late queued dispute becomes a ticket silently.
- G-10 Test flag, suspended state, unanswered count not served.
- G-11 «تصحيح مبلغ الاستلام» (RA) vs «تصحيح دفعة الاستلام» (server); cash-question debit unlabelled; two lines missing from §12.5.
- G-12 Account events not followed; overdue polled 15 min.
- G-13 The foreground service does not own the WebSocket (arch §12.2); Windows ignores Focus Assist.
- Built-only: redelivery badge, busy-mode text, «غير مفعّل» pill. Differs: keep-screen-on always on; owner ringing-off prompts silent full-screen; sign-out icon without confirm.

## Decisions (owner, 2026-12-02)

- D-1 Owner device with ringing off: silent strip «طلب جديد #… — يرن على أجهزة الاستقبال» + «عرض»; no takeover, pickup too.
- D-2 Android 14+: request the full-screen intent in the device check; fallback heads-up with a looping alarm; no overlay permission; verify Play policy at submission.
- D-3 One ring layer over every screen.
- D-4 Delivered stays in «مع الكابتن» marked «تم التسليم» until the 10-min window ends; §8.2 aligned.
- D-5 Unanswered-today banner right after #3.
- D-6 The texts in this file are the starting set, reviewed in phase 4.
- D-7 Rail = the same four; sign-out in «هذا الجهاز» with the last-receiving-device warning; status commands retry with «جارٍ الإرسال…»; portal pointer line on reports and statements.
- Q-3 An unnamed device does not ring.
- Q-4 Active-order rings show over maintenance.
- Q-6 #10 captain waiting and #11 prep late become real pushes.
- Q-8 Free redelivery: «إعادة توصيل مجانية — لا دفع عند الاستلام», confirm only.

## Follow-ups

- RA §8.2: delivered orders stay until the dispute window ends (D-4).
- RA §6.3: unanswered-today banner after #3 (D-5).
- RA §4.4, §8.10: ringing-off strip replaces silent prompts (D-1).
- RA §21.4: close with D-2; release checklist: Play full-screen declaration.
- RA §16, `notifications`: send #10 and #11 as push (Q-6); targets for #3, #21–25, #33 (G-5).
- RA §4.7, `restaurants`: status commands take an idempotency key and retry (D-7, G-8).
- RA §5.2.5.1, §4.6, `restaurants` devices: an unnamed device is not receiving (Q-3).
- RA §4.10: active-order rings over maintenance (Q-4).
- RA §8.2, §8.10, domain re-delivery: card and confirm-only prompt (Q-8).
- RA §14.3: sign-out confirm with last-device warning; §11, §12.3: portal pointer line (D-7).
- RA App. B: add the D-6 texts after the phase 4 review.
- `restaurants`: serve unanswered-today count, suspended state, test flag (G-10).
- `orders` pickup dispute: say when a late dispute became a ticket (G-9).
- Merchant order DTO: captain photo and ETA (G-6).
- RA §12.5, `ledger`: one set of exception labels (G-11).
- App: follow §18 account events (G-12); service owns the socket, read Focus Assist (G-13).

## Sources

- Specs: RA (all sections), AP §9.6, CU U3, architecture §8.3, §12.2, `docs/domain/`; [`00-framing.md`](00-framing.md), [`01-research.md`](01-research.md), [`02-definition.md`](02-definition.md); phase 3 inventories of the built app, API, realtime, push and strings (2026-12-02).
- [Uber Eats Orders: a new order as a banner while busy](https://merchants.ubereats.com/ar/en/resources/learning-center/uber-eats-orders-app/) (n.d., read 2026-12-02).
- [web.dev offline UX guidelines](https://web.dev/articles/offline-ux-design-guidelines) (2016-11-10).
- Android: [notification permission](https://developer.android.com/develop/ui/views/notifications/notification-permission), [Android 14 full-screen intents](https://developer.android.com/about/versions/14/behavior-changes-14), [Play policy](https://support.google.com/googleplay/android-developer/answer/13392821), [AOSP limits](https://source.android.com/docs/core/permissions/fsi-limits), [deep links](https://developer.android.com/guide/navigation/design/deep-link), [notification navigation](https://developer.android.com/develop/ui/views/notifications/navigation) (n.d., read 2026-12-02).
- [AWS backoff with jitter](https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter) (2019-12-05).
