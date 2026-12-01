# Phase 3: Captain app flows

Approved by the owner on 2026-12-02. Shared rules (state codes, tags, marks, cross-surface rules) in [`03-flows.md`](03-flows.md); sources at the end.

Surface: `apps/captain` (Flutter, Android 8.0+, iOS 15.5+). CA spec items are written CA-Cn and CA-Kn (CA §2.1–2.2), so they do not clash with the phase 1 hypotheses (K1–K5, C2, C4, R4, O1, T).

## Screen map

Status: built 32 · differs 20 · missing 9 · built-only 2.

| ID    | Screen                                | Spec §          | Status     | Note                               |
| ----- | ------------------------------------- | --------------- | ---------- | ---------------------------------- |
| CA-01 | Starting (session read)               | —               | built-only | Spins forever on error             |
| CA-02 | Entry «انضم ككابتن» · «تسجيل الدخول»  | §5.1            | missing    | No app signs in yet                |
| CA-03 | Phone (shared `core_auth`)            | §4.9, arch §8.3 | missing    | Logic built                        |
| CA-04 | Code, incl. ops-code mode             | §4.9            | missing    | Logic built                        |
| CA-05 | Sign-in refusal notice                | §4.9, App. B    | missing    | Strings exist                      |
| CA-06 | Session ended                         | §4.9, §14 #32   | missing    | Also release, termination          |
| CA-07 | Blocking: forced update / maintenance | §4.2, §4.8      | differs    | Built exempts online captains (D2) |
| CA-08 | Terms «الشروط»                        | §4.8            | built      |                                    |
| CA-09 | Not found                             | —               | built-only |                                    |
| CA-10 | Application form, 5 steps             | §5.2            | differs    | Vehicle papers in step 3           |
| CA-11 | Document capture (sheet)              | §5.3            | differs    | No ID guide frame, no PDF          |
| CA-12 | Application status, 7 stages          | §5.4            | differs    | Office as a link, not a map        |
| CA-13 | Welcome tour + setup                  | §5.5            | differs    | Device check moves here (D8a)      |
| CA-20 | Home «الرئيسية»                       | §6.1, §7        | differs    | No KPIs, block banner, order card  |
| CA-21 | Earnings «أرباحي»                     | §10.6           | differs    | This week's orders only            |
| CA-22 | Statements «كشف الأسبوع»              | §10.7           | built      |                                    |
| CA-23 | Statement detail                      | §10.7           | built      |                                    |
| CA-24 | Custody «عهدتي»                       | §10.2–10.4      | built      | Desk difference entry (D5)         |
| CA-25 | More «المزيد»                         | §6.2            | built      | Adds work rules, FAQ               |
| CA-30 | Offer, full screen                    | §8.2–8.4, §4.4  | differs    | Text countdown, no map, tabs only  |
| CA-31 | Offer outside the app                 | §4.4, §18       | built      | Critical Alerts pending Apple      |
| CA-32 | Active order «الطلب الجاري»           | §9.1–9.6        | differs    | Built as Home body; own route (D1) |
| CA-33 | Payment at the door                   | §9.7            | differs    | Built inline in step 4             |
| CA-34 | Collect after ops outcome             | §9.10           | built      |                                    |
| CA-35 | Handover, giving captain              | §9.10.1         | differs    | Distance text, no live map         |
| CA-36 | Handover, receiving captain           | §9.10.1         | built      |                                    |
| CA-37 | «مشكلة» sheet                         | §9.11           | built      |                                    |
| CA-38 | Reason sheet                          | App. C          | built      |                                    |
| CA-39 | Pickup-amount dispute sheet           | §9.4            | built      |                                    |
| CA-40 | «طوارئ» hold control                  | §9.11           | built      |                                    |
| CA-41 | Order summary                         | §9.8            | built      |                                    |
| CA-42 | Order-left cards                      | §9.10–9.12      | built      | Shown over tabs only               |
| CA-43 | Hand-in reminder                      | §7.5            | built      |                                    |
| CA-44 | Online blocks sheet                   | §7.2, §6.3      | differs    | Built as one snackbar              |
| CA-45 | Max pickup ask                        | CA-K2           | built      |                                    |
| CA-46 | Active-order bar                      | §6.2            | differs    | Tabs only                          |
| CA-47 | Last-order control                    | §7.3            | built      |                                    |
| CA-50 | «أدائي»                               | §11             | built      |                                    |
| CA-51 | «اعتراض»                              | §11.3           | built      |                                    |
| CA-52 | «السجل» + detail                      | §9.13           | built      |                                    |
| CA-53 | «ملفي» + pay table                    | §12.1, §12.5    | built      |                                    |
| CA-54 | «المستندات»                           | §12.2           | built      |                                    |
| CA-55 | «العقد والعدة»                        | §12.3–12.4      | differs    | No contract scan                   |
| CA-56 | Peak windows                          | §12.5           | built      |                                    |
| CA-57 | «الإعدادات»                           | §10.5           | differs    | Generic failure mid-order          |
| CA-58 | «فحص الجهاز»                          | §4.5            | differs    | No brand screenshots               |
| CA-59 | «الدعم» + «بلاغاتي»                   | §13             | differs    | No link to «الرسائل»               |
| CA-60 | Report a problem                      | §13             | built      |                                    |
| CA-61 | «الرسائل»                             | §7.6, §13       | missing    |                                    |
| CA-62 | «قواعد العمل»                         | §4.8, §11.4     | built      |                                    |
| CA-63 | «الأسئلة الشائعة»                     | §13             | built      |                                    |
| CA-B1 | No connection (red)                   | §4.6, §6.3 #1   | differs    | Tabs only, under B8                |
| CA-B2 | Emergency stop (red)                  | §6.3 #2         | built      |                                    |
| CA-B3 | Online block (red)                    | §6.3 #3         | missing    |                                    |
| CA-B4 | Device check failed (yellow)          | §6.3 #4         | built      |                                    |
| CA-B5 | Cash 80%+ (amber)                     | §6.3 #5         | built      | Home only                          |
| CA-B6 | Document expiring (amber)             | §6.3 #6         | built      | Home only                          |
| CA-B7 | Ops announcement (blue)               | §6.3 #7         | missing    |                                    |
| CA-B8 | Update available (grey)               | §6.3 #8         | differs    | Drawn first, spec last             |
| CA-B9 | «موقعك لا يصل» (red)                  | — (I, D3)       | missing    | New                                |
| CA-N1 | Transient notice                      | §4.6, §14       | built      | Events also as a line on CA-32     |
| CA-S1 | Foreground notification               | §4.3            | built      |                                    |
| CA-S2 | Other notifications                   | §14             | differs    | 5 targets unmapped (D8e)           |

```mermaid
flowchart TD
  open([App opens / push tap]) --> CA01["CA-01 Starting"]
  CA01 -->|signed out| CA02["CA-02 Entry"]
  CA01 -->|platform block, no active order| CA07["CA-07 Update / maintenance"]
  CA01 -->|applicant| CA10
  CA01 -->|captain| HOME
  CA01 -->|active order| CA32
  CA02 --> CA03["CA-03 Phone"] --> CA04["CA-04 Code"]
  CA03 -->|unavailable| CA04
  CA03 -->|refusal| CA05["CA-05 Refusal"]
  CA04 -->|refusal| CA05
  CA04 -->|no account| CA10["CA-10 Application"] --> CA12["CA-12 Status"]
  CA04 -->|application sent| CA12
  CA04 -->|captain| HOME
  CA12 -->|مفعّل| CA13["CA-13 Tour + device check + setup"] --> HOME
  subgraph Tabs
    HOME["CA-20 Home"]
    EARN["CA-21 Earnings"] --> CA22["CA-22 Statements"] --> CA23["CA-23 Statement"]
    CUST["CA-24 Custody"]
    MORE["CA-25 More"]
  end
  MORE --> CA50["CA-50 Performance"] --> CA51["CA-51 Appeal"]
  MORE --> CA52["CA-52 History"]
  MORE --> CA53["CA-53 Profile"] --> CA54["CA-54 Documents"]
  CA53 --> CA55["CA-55 Contract"]
  CA53 --> CA56["CA-56 Peak"]
  MORE --> CA57["CA-57 Settings"] --> CA58["CA-58 Device check"]
  MORE --> CA59["CA-59 Support"] --> CA60["CA-60 Report"]
  CA59 --> CA61["CA-61 Messages"]
  MORE --> CA62["CA-62 Work rules"]
  MORE --> CA63["CA-63 FAQ"]
  HOME -->|متصل refused| CA44["CA-44 Blocks"]
  HOME -->|offline with custody| CA43["CA-43 Hand-in"]
  ANY(("any screen")) -.->|offer| CA30["CA-30 Offer"]
  CA30 -->|قبول| CA32["CA-32 Active order"]
  HOME -->|افتح الطلب| CA32
  CA32 --> CA41["CA-41 Summary"] --> HOME
  CA32 -.->|order leaves| CA42["CA-42 Card"] --> HOME
  ANY -.->|session ended| CA06["CA-06 Signed out"] --> CA02
```

One order:

```mermaid
stateDiagram-v2
  [*] --> Offer: offer 45 s
  Offer --> Step1: قبول / assignment
  Offer --> [*]: رفض / expired / gone
  Step1 --> Step2: 150 m or ops record
  Step2 --> Pending: دفعت للمطعم واستلمت الطلب
  Pending --> Step2: amount / incomplete
  Pending --> Step3: confirmed / 60 s / ops
  Step3 --> Step4: وصلت (200 m or reason)
  Step4 --> Summary: تم التسليم
  Step3 --> Collect: ops outcome with amount
  Step4 --> Collect
  Collect --> Summary
  Step1 --> Card: withdrawn / cancelled
  Step2 --> Card
  Pending --> Card: cancelled
  Step3 --> Giver: handover
  Step4 --> Giver
  Giver --> Card: second captain confirmed
  Step3 --> Card: outcome failed
  Step4 --> Card
  Summary --> [*]
  Card --> [*]
```

## Navigation

- **Root:** 4 bottom tabs «الرئيسية» · «أرباحي» · «عهدتي» · «المزيد», text + icon [§6.2, Pr6]. «المزيد» screens push above the tabs; each tab keeps its stack.
- **Active order (D1):** CA-32 is its own full-screen route: map with the step card over it. It opens by itself on accept, assignment, handover receipt and every app open with an active order. Home shows a large card (step, the step's money figure, «افتح الطلب»); every other screen, pushed ones included, shows CA-46 «الطلب الجاري — الخطوة {n}». The step button lives only on CA-32 [Pr3].
- **Sheets** CA-37/38/39/43/44 are modal on their screen; CA-41 and CA-42 are modal over CA-32 or Home.
- **Guards:** signed out → CA-02; session unread → CA-01; applicant → CA-10/12, CA-08, CA-62 only; platform block → CA-07 unless an active order; a signed-in captain never sees CA-02 or CA-10.

**Interrupts** (one global layer above the root navigator):

| Priority | Interrupt                       | Covers                                                              | Sound                    | Dismiss                           |
| -------- | ------------------------------- | ------------------------------------------------------------------- | ------------------------ | --------------------------------- |
| 1        | CA-06 session ended             | everything                                                          | —                        | → CA-02                           |
| 2        | CA-07 update / maintenance (D2) | everything but CA-32 with an active order                           | —                        | clears by itself                  |
| 3        | CA-30 offer                     | every in-app screen, sheet, card and pushed screen; not CA-02–CA-13 | ring loop, alarm stream  | answer / expiry / gone            |
| 4        | CA-42 order-left card           | CA-32, Home                                                         | cancellation sound       | «حسناً» (ack)                     |
| 5        | CA-41 summary, CA-43 hand-in    | Home                                                                | —                        | «استمر» / «إنهاء العمل» / «حسناً» |
| 6        | Sheets CA-37/38/39/44           | their screen                                                        | —                        | close                             |
| 7        | Banners CA-B1…B9                | top of every screen                                                 | B1 at 30 s, B2, B9 chime | auto                              |
| 8        | CA-N1 notices                   | bottom                                                              | per §14                  | auto; order events also lasting   |

An offer never stacks on an active order (§7.1); 3 and 4 meet only after a withdrawal or cancellation: the offer covers the card, the card returns after the answer.

**Banners:** §6.3 order (B1 no connection, B2 stop, B3 block, B9 location, B4 device, B5 cash, B6 document, B7 announcement, B8 update last). At most 2 stacked, the rest as «+{n}»; on CA-32 only B1, B2 and B9 show, the rest wait on Home [I, Pr4].

**Back:** CA-32 → Home (card stays); CA-30 blocked (answer or expiry); a sheet closes keeping its input [I]; Home leaves the app, the foreground service keeps the captain online [§4.3]; CA-06/CA-07 leave the app. During `pickup_pending` back is allowed; the 60 s run on the server.

**Push landing** (explicit deep link, synthetic back stack; if the target moved on, land anyway and show the K state) [RSO 4.1–4.4]:

| Target                              | Lands on                               | Back stack            |
| ----------------------------------- | -------------------------------------- | --------------------- |
| `offer` #1                          | Home + CA-30, or «لم يعد العرض متاحاً» | Home                  |
| `order` #4–10, 13, 13a              | CA-32, or CA-42 if the order left      | Home → CA-32          |
| `custody` #15–17, 19, 30 correction | CA-24                                  | Custody               |
| `statement` #20                     | CA-23                                  | Earnings → Statements |
| `earnings` #14, #21                 | CA-21                                  | Earnings              |
| `captain.availability` #3, 18, 26   | Home (state + reason line)             | Home                  |
| `captain.message` #24               | CA-61                                  | More → Support        |
| `peak_bonus` #23                    | Home (peak line)                       | Home                  |
| `pay_table` #22                     | CA-53 pay table                        | More                  |
| `performance` #25                   | CA-50                                  | More                  |
| `documents` #27 / `contract` #28    | CA-54 / CA-55                          | More → Profile        |
| `application` #29                   | CA-12                                  | —                     |
| `ticket` #30                        | CA-59 «بلاغاتي»                        | More                  |

## Flows

Actors: Cap captain, Srv server, Rst restaurant, Cus customer, Ops operations.

### F-CA-01 Entry and sign-in — C1, F1, Pr5, Pr6

1. Signed out → CA-02 → CA-03: phone, picker pins «سوريا +963», «تركيا +90»; «إرسال الرمز» → Q (server waits ≤10 s).
2. Request branches: `not_on_whatsapp` → V «هذا الرقم غير مسجّل على واتساب»; `resend_wait`/`hourly_limit`/`ip_limit` → countdown from `retryAfterSec`; `daily_limit` → XF + call/WhatsApp ops; `unavailable` → X + «لديّ رمز من العمليات», «اتصال بالعمليات», «واتساب العمليات» [§4.9]; `not_registered` → CA-05 + «انضم ككابتن»; `contract_ended`, `app_check_failed` → CA-05.
3. CA-04: «أرسلنا الرمز إلى واتساب على الرقم {phone}», 6 digits, paste; resend after 60 s; valid 5 min; 5 tries (`wrong_code` + attempts left; `code_expired`, `attempts_used` → new request).
4. Ops-code mode: Ops verify by phone and issue a 6-digit code (10 min, one use); CA-04 shows the ops hint [§4.9, arch §8.3.5].
5. Sign-in: `active_order_elsewhere` → CA-05 «…اتصل بالعمليات لتحرير جهازك القديم.» Else: no account → CA-10; application → CA-12; captain → Home, or CA-32 with an active order.
6. Network → X «تعذّر الاتصال بالخادم، حاول مرة أخرى», input kept. Delivery status «أُرسل / وصل / لم يصل بعد؟» waits for a server slice (backlog).

### F-CA-02 Session and device release — K5, F10, Pr1

1. Sign-in elsewhere → session ended (realtime 4501) → old device CA-06; tracking stops, pending commands dropped.
2. Phone lost mid-order: Ops «تحرير الجهاز» → sign-in on the new phone → CA-32 at the current step; location asked again.
3. No phone at all: Ops record delivery on his behalf (AP §9.3.2); he sees it later in CA-52.
4. 401 → one refresh → CA-06 (variant text for termination, forced sign-out [I]). No idle expiry [§4.9].

### F-CA-03 Application — K5, Pr5

1. Step 1 name, birth date (≥18), neighbourhood → draft created; `invalid_name`, `too_young`, `unknown_zone` inline.
2. Step 2 vehicle (4 types, plate for motor, «نقبل المركبات المرخّصة فقط») and its papers [§5.2; built: step 3].
3. Step 3 documents via CA-11: camera with ID guide frame, front camera for the photo, camera or file (PDF) for registry and criminal record with issue date; blur/dark check → «أعد التصوير»; tile «بانتظار التحقق» / «مقبول» / «مرفوض: {السبب}» + «رفع نسخة جديدة».
4. Step 4 terms + work rules (CA-08, CA-62); `terms_outdated` → reload.
5. Step 5 review; «إرسال الطلب» disabled until complete; `incomplete` + `missing[]` → jump to the step.
6. CA-12 stages: «جديد», «قيد المراجعة» (+ «يرجى رفع {المستند}: {السبب}»), «مقابلة وتدريب» (day, time, office on a map), «بانتظار العدة», «قائمة انتظار», «مرفوض» (+ «يمكنك التقديم مجدداً بعد {التاريخ}» → prefilled re-apply), «مفعّل» → CA-13. Push #29 each change.
7. Failures: step save offline → X inline, input kept [I]; zones fail → P with retry [I]. Ops see the application; duplicate check is silent.

### F-CA-04 Activation and setup — K1, K2, Pr1

1. CA-13 tour, 5 pages (going online, offer, order, custody, earnings).
2. Device check CA-58 at the end of the tour; if skipped, before the first «متصل» (D8a).
3. Setup: «أقصى مبلغ أحمله» (base, «بلا حد»), «العملات التي أحملها» → «ابدأ العمل» → Home offline. Example line «لن تصلك عروض تدفع فيها للمطعم أكثر من {المبلغ}» [I].

### F-CA-05 Going online — K1, K2, K3, Pr1, Pr5

```mermaid
flowchart TD
  A["Home: متصل"] --> B{"Device check done on this phone?"}
  B -->|no| C["CA-58"] --> D
  B -->|yes| D{"Notifications"}
  D -->|denied: warn only| E{"Location Always + precise"}
  E -->|denied / off| E1["Rationale sheet + فتح الإعدادات; stays offline"]
  E -->|ok| F{"Mock location?"}
  F -->|yes| F1["CA-44 mock row"]
  F -->|no| G{"Max pickup unanswered?"}
  G -->|yes| G1["CA-45"] --> H
  G -->|no| H["POST online, Q"]
  H -->|200| I["متصل متاح + CA-S1"]
  H -->|online_blocked| J["CA-44 rows + CA-B3"]
  H -->|network| K["Q kept; CA-B1"]
```

Pre-flight order: device check (first time) → notifications → call permission (Android) → location (Android foreground service; iOS «دائماً») → one fix (mock, accuracy) → max pickup ask → command. Ops then see him on the live map; dispatch considers him (§8.1).

CA-44, one row per block with its next step [§7.2]; the blocks stay on Home as CA-B3 until cleared; a hand-in receipt lifts `closed_due` at once [§10.3]:

| Block                   | Text                                                                     | Next step                |
| ----------------------- | ------------------------------------------------------------------------ | ------------------------ |
| `closed_due`            | «لديك نقد غير مسلّم من يوم {التاريخ}: {المبلغ}…» + office hours now/next | «موقع المكتب» (map)      |
| `cash_limit`            | «بلغت حد العهدة ({المبلغ}). سلّم النقد في المكتب لتصلك العروض.»          | «موقع المكتب», «عهدتي»   |
| `document_expired`      | «انتهت صلاحية {المستند}…»                                                | «رفع نسخة جديدة» → CA-54 |
| `suspended`             | «حسابك موقوف حتى {التاريخ}: {السبب}»; switch disabled                    | «اعتراض» → CA-51         |
| `terms_not_accepted`    | —                                                                        | CA-08 directly           |
| `version_below_minimum` | —                                                                        | CA-07                    |
| `simulated_location`    | «أوقف تطبيقات تغيير الموقع لتتمكن من الاتصال.»                           | «حاول مجدداً»            |
| `contract_ended`        | «انتهى تعاقدك مع FOX DROP.»                                              | «اتصال بالعمليات»        |
| unknown                 | «تعذّر الاتصال الآن»                                                     | «حاول مجدداً»            |

Wolt shows the limit, the deposit place on a map and its hours (RPO 3.3.1): every money block carries the exact amount, the office map and hours [I].

### F-CA-06 Online states and blocks while online — K1, K4, Pr1, Pr2

| Trigger                                             | Home shows                                      | Offers | Sound      |
| --------------------------------------------------- | ----------------------------------------------- | ------ | ---------- |
| Online, eligible                                    | «متصل متاح» + cash block + limit bar            | yes    | —          |
| Cash ≥80%                                           | CA-B5 «اقتربت من حد العهدة…»                    | yes    | chime #15  |
| Cash 100%                                           | «لا تصلك عروض» + limit text + office map        | no     | chime      |
| 06:00 cutoff, `closed_due`                          | «سلّم نقد أمس قبل {الساعة} لتستمر العروض» (4 h) | 4 h    | chime #17  |
| Grace granted                                       | «مُنحت مهلة حتى {الساعة}»                       | yes    | silent #18 |
| Grace or 4 h ended                                  | «لا تصلك عروض» + reason + office                | no     | chime [I]  |
| Document expired (D8b)                              | «لا تصلك عروض» + «انتهت صلاحية {المستند}…»      | no     | chime [I]  |
| Mock location                                       | «لا تصلك عروض» + mock text                      | no     | —          |
| New terms / version below minimum                   | nothing until next «متصل»                       | yes    | —          |
| Maintenance, no order (D2)                          | CA-07; set offline with the maintenance reason  | no     | —          |
| Suspension / force offline / contract end, no order | offline + reason                                | no     | chime #26  |
| Same, with an order                                 | CA-47 imposed, reason, no switch (CA-K18)       | no     | chime #26  |
| Emergency stop                                      | CA-B2                                           | none   | chime #31  |
| 3 offers unanswered                                 | offline + «لم ترد على 3 عروض متتالية…»          | no     | chime #3   |
| Peak window                                         | «مكافأة الذروة الآن: +{المبلغ}…»                | —      | chime #23  |

Two thresholds as Wolt: 80% warning, 100% stop (RPO 3.3.1). Custody «عليك تسليم {المبلغ}» and «أرباح اليوم» are separate labelled groups, never summed (Swiggy, RPO 3.1.4) [I, K4].

### F-CA-07 Going offline, last order, hand-in — K4, Pr1

1. No order: «غير متصل» → Q → offline, tracking stops; custody above `captain.remit_tolerance` → CA-43 «عليك تسليم {المبلغ}. المكتب مفتوح حتى {الساعة}.» or «…يفتح {اليوم} {الساعة}.» + map.
2. With an order: the switch becomes «لا أريد طلبات جديدة» (CA-K13); `active_order` elsewhere → «لا يمكنك… أثناء طلب».
3. In last-order mode, when the order leaves → offline after the summary or card → CA-43 if holding cash.
4. After can't-complete, emergency or handover → offline when the order leaves (CA-K17); other withdrawals → available.
5. 22:00 push #16 with today's custody and the office open → CA-24.

### F-CA-08 Offer — K1, K2, K5, Pr1, Pr2, Pr3

```mermaid
flowchart TD
  S["Srv: offer opened, 45 s server clock"] --> R{"App state"}
  R -->|foreground| O["CA-30 over any screen + ring + vibration"]
  R -->|Android background| A14{"Full-screen permission?"}
  A14 -->|granted or below 14| FS["Full-screen over lock screen"] --> O
  A14 -->|denied: normal path| HU["Heads-up + looping alarm; tap"] --> O
  R -->|iPhone background| IOS["Time-sensitive, 30 s sound; critical if granted"] -->|tap| O
  O -->|قبول| Q1["Q"]
  Q1 -->|ok| ORD["CA-32 step 1"]
  Q1 -->|offer_unavailable / unknown_offer| G["Close: لم يعد العرض متاحاً"]
  Q1 -->|captain_not_eligible / simulated_location| G2["Close + reason"]
  O -->|رفض| D["Close, no reason"]
  O -->|expiresAt| E["Close: انتهى العرض; count +1"]
  E -->|3rd in a row| OFF["Offline + chime #3"]
  O -->|taken / withdrawn| G
```

1. Reading order: pay, largest («35 ₺», «يشمل مكافأة الذروة +5 ₺», «قد يُضاف أجر انتظار»); «تدفع للمطعم: 400 ₺»; «تقبض من الزبون: 410 ₺»; restaurant · distance; neighbourhood · trip; prep; map (restaurant, neighbourhood, no pin); countdown ring [§8.2, Pr2; Uber RPO 3.1.1].
2. Variants: «تعيين من العمليات» (counts toward the 3); above max «المبلغ أكبر من الحد الذي حددته — اقبل فقط إذا كان معك ما يكفي»; handover «استلام من كابتن» + «لا تدفع شيئاً» + first captain's position.
3. «قبول» full width, ≥64 dp (D8f); «رفض» secondary, set apart. No decline reason (D8g).
4. Weak network: Q until the server answers, even past `expiresAt`; the server decides [I, Pr5]. The ring stops on tap.
5. Manual assignment without accept: chime + «عيّنتك العمليات على طلب #{رقم}» → CA-32.
6. Others: Rst «بانتظار كابتن»; Ops see "offered"; on expiry the next captain gets it. F5: Ops send manual offers, with override.

### F-CA-09 Step 1: to the restaurant — K3, F5, Pr3, Pr4

1. Card over the map: restaurant, address, route + ETA (straight line × 1.3 marked «تقريبي» [I]), «قيد التحضير — جاهز بعد {د} د» or «جاهز», order number + item count, «تدفع للمطعم: {المبلغ}». «ابدأ الملاحة» (Google Maps; iPhone Google or Apple by preference [§4.6]), «اتصال بالمطعم».
2. «وصلت إلى المطعم» (full width, ≥64 dp): disabled outside 150 m «اقترب من المطعم لتأكيد الوصول»; inside, banner «هل وصلت إلى المطعم؟» + chime [I].
3. Accuracy worse than 100 m → «إشارة الموقع ضعيفة — اتصل بالعمليات لتسجيل وصولك»; Ops record (CA-K3) → step 2 «سجّلت العمليات وصولك» [I].
4. Refusals: `too_far_from_restaurant` (distance), `weak_location`, `stale_location` «انتظر تحديث موقعك ثم حاول» [I], `simulated_location`, `not_online`, `order_state_changed` → K.
5. Ready chime #5 may come here. Effect: Rst «وصل الكابتن»; Ops see him there. Geofence only in V1 (Deliveroo NFC, RPO 1.4.2); K3 measured by ops-recorded arrivals.

### F-CA-10 Step 2: wait, check, pay, 60 s — K1, R4, F7, F8, F9, Pr2, Pr3

1. «تنتظر منذ {د} د»; at the later of arrival and due time + 10 min, «بدأ احتساب أجر الانتظار» (silent #6); nothing implies pay from arrival. Rst chime at 10 min; Ops warning (F8).
2. Checklist (qty, options, notes, tick) + «بعد تأكيد الأصناف يصبح أي نقص من مسؤوليتك»; payment hidden until all ticked (CA-C7).
3. Blocks (F7): item report → «بانتظار تعديل الطلب من العمليات»; unacknowledged edit → «بانتظار تأكيد المطعم للتعديل». Edit → chime + «تم تعديل الطلب — المبلغ الجديد للمطعم {المبلغ}، للتحصيل {المبلغ}», changed lines un-ticked [I]; already paid → «سوِّ الفرق مع المطعم مباشرة» [§9.10].
4. «ادفع للمطعم: {المبلغ}» + proposed line or «تقسيم المبلغ أو تعديله» (one field per accepted currency, live total). Free re-delivery → «لا تدفع شيئاً».
5. «دفعت للمطعم واستلمت الطلب» → `pickup_pending` «بانتظار تأكيد المطعم» + 60 s ring (server clock).
6. Results: confirmed or 60 s → «تم الاستلام — توجّه إلى الزبون» → step 3; Ops → «أكّدت العمليات الاستلام»; amount refused → «المطعم يفيد بأنه استلم {المبلغ}. أكمل المبلغ ثم أعد التأكيد.» (#8); incomplete → checklist reset.
7. Refusals: `amount_mismatch`/`invalid_lines` → «المبلغ لا يطابق المطلوب»; `currency_not_accepted` → «المطعم لا يقبل {العملة}» [I]; `item_report_open`, `edit_unacknowledged` → block text. Cancelled while pending → CA-42 with the cash instruction.
8. After pickup: overpaid → «مشكلة» → «مشكلة في مبلغ الاستلام» → CA-39 → ticket (`pickup_already_disputed`, `no_difference`). Rst dispute within 10 min → chime «فتح المطعم بلاغاً عن مبلغ الاستلام…», order continues.
9. Rst sees the amount per currency and «تأكيد الاستلام»; custody moves only on confirmation.

### F-CA-11 Step 3: to the customer — C2, F11, F14, Pr2

1. Shown only now: name or recipient, pin + route, address (building, floor, landmark, directions), notes, «تقبض من الزبون: {المبلغ}» + equivalents, «الزبون سيدفع بـ {العملة}», «التسليم المتوقع قبل {الساعة}».
2. «ابدأ الملاحة», «اتصال بالزبون», «واتساب الزبون» (number fetched per tap, logged, never shown).
3. «وصلت»: inside 200 m a banner + chime suggests it [§9.6]; beyond 200 m it opens CA-38 away reasons.
4. Items removed / fee lowered → «حُذفت أصناف من الطلب — المبلغ الجديد للتحصيل {المبلغ}» (#10); time changed → silent, «تغيّر» marker (D8d). Late +20/+45: nothing for the captain [I].
5. Cus sees him on the map (10 s) and can call; Rst «مع الكابتن».
6. Wrong address (F14, D6): call, WhatsApp, away reason, «مشكلة» → «العنوان خاطئ» (urgent ticket).

### F-CA-12 Step 4: door, pings, no answer — C2, C5, F12, Pr1

1. «وصلت» → Cus «الكابتن عند الباب».
2. Door panel: «تنبيه الزبون» at `nextPingAt`; «التنبيهات المتبقية: {n}»; «التنبيه التالي الساعة {…}» (3 pings, ≥5 min apart). Answer → chime «الزبون رأى التنبيه وهو قادم» / «…يتواصل مع المستلم».
3. Before `reportableAt`: «يظهر «الزبون لا يستجيب» الساعة {…}»; after 15 min and 3 pings: «الزبون لا يستجيب» → «العمليات تراجع الطلب — انتظر تعليماتهم».
4. Ops: «انتظر» + message → chime + lasting line, button returns at the next `reportableAt`; or outcome `fake`/`failed_other` → CA-42 with the food instruction.
5. Customer appears → CA-33 always reachable. Same shape as DoorDash's wait timer (RPO 3.2.2), with Ops deciding.

### F-CA-13 Payment at the door — C4, K4, F13, Pr2, Pr3

```mermaid
flowchart TD
  A["CA-33: المبلغ المطلوب base + equivalents"] --> B["Received lines per currency, exact-fill buttons"]
  B --> C["Change: base if all received in base, else typed per currency"]
  C --> D["Tip line"] --> E["تم التسليم, Q"]
  E -->|ok| S["CA-41"]
  E -->|shortfall_reason_required| F["Shortfall + reasons incl. لا يوجد باقٍ"] --> E
  E -->|overpaid| G["سجّل الباقي الذي أعدته للزبون"] --> C
  E -->|amount_due_changed| H["New amount, lines kept"] --> B
  E -->|too_far_from_customer| I["Away reasons"] --> E
  E -->|invalid_lines / currency_not_accepted| J["V on the line"] --> B
```

1. Own screen from step 4's «الدفع والتسليم» [§9.6]; one action «تم التسليم».
2. Amount due (base, large) + rounded equivalents; received lines, pay-in currency first; change in base or split; tip recorded as change (CA-K14) «إذا ترك لك الزبون الباقي إكرامية فهو لك، سجّله كأنك أعدته».
3. Live check «صافي المقبوض {…} — المطلوب {…}» before sending [I, Pr2].
4. Server (snapshot rates): shortfall → reasons «الزبون لا يملك المبلغ كاملاً», «لا يوجد باقٍ» (D4), «خطأ في العد», «أخرى» → Ops «نقص في التحصيل»; overpaid → refused; changed → reload.
5. Weak network: amount from cache «آخر تحديث {الساعة}»; «تم التسليم» queues with the same key, lines lock (Uber RPO 3.2.3) [I, Pr5].
6. Cus sees «تم التسليم» and what was received/returned; Ops get «تسليم بعيد عن العنوان» if away.

### F-CA-14 Summary — K4, K5, Pr2

1. CA-41: «ربحت من هذا الطلب: {الأجر}» by part (base, distance, «إكمال للحد الأدنى», waiting, peak, «تعويض»); then a separate custody block «تغيّرت عهدتك: {+المبلغ}», «عليك تسليم اليوم: {المجموع}» [I, K4; Careem].
2. «استمر» or «إنهاء العمل» (offline + CA-43); an offer may cover it. Last-order mode → offline.

### F-CA-15 Changes by operations — K4, F7, F9, F10, Pr1

| Change                      | Captain sees                                                    | Sound        | Next      |
| --------------------------- | --------------------------------------------------------------- | ------------ | --------- |
| Edit before pickup          | changes + new amounts; checklist refresh; settle-in-person line | chime #10    | step 2    |
| Items removed after pickup  | new collect amount; door amount flagged                         | chime        | step 3/4  |
| Fee lowered after pickup    | new collect amount                                              | chime        | step 3/4  |
| Prep / promised time        | new value + «تغيّر»                                             | silent       | same      |
| Withdrawn before pickup     | CA-42 «سُحب منك الطلب: {السبب}» + cash instruction if arrived   | cancellation | CA-K17    |
| Cancelled                   | CA-42 «أُلغيت المهمة: {السبب}» + cash + «تعويض: {المبلغ}»       | cancellation | CA-K17    |
| Cancelled, early assignment | CA-42 «أُلغي الطلب #{رقم}» (#12, D8e)                           | cancellation | available |
| Outcome, captain at fault   | CA-42 + «خُصم من مستحقاتك {المبلغ}: {السبب}»; line in CA-21     | silent #14   | CA-K17    |
| Outcome with amount         | «أنهت العمليات الطلب: {النتيجة}. اقبض {المبلغ}.» → CA-34; busy  | chime        | summary   |

### F-CA-16 Handover — F10, Pr1

1. Giver CA-35: «تبحث العمليات عن كابتن…» → «سيستلم الكابتن {الاسم} الطلب منك. انتظره في موقعك.» + receiver's live position (15 s) + call.
2. Receiver: CA-30 handover variant → CA-36 to the giver's live position; «استلمت الطلب من الكابتن {الاسم}» within 200 m; `too_far_from_captain` (no position → «موقع الكابتن غير معروف»).
3. Confirmed: giver CA-42 «سلّمت الطلب للكابتن {الاسم}», offline, pickup payment stays in custody (desk repays); receiver step 3/4, collects and earns.
4. Cus «تغيّر الكابتن: {الاسم} يكمل توصيل طلبك»; Rst sees the change.

### F-CA-17 Can't complete, failed orders — K1, F10, F12, Pr1, Pr8

1. «مشكلة» on every step → CA-37: call, WhatsApp, quick reason (7), «لا أستطيع إكمال الطلب».
2. Can't complete → CA-38 («عطل في المركبة», «حادث», «ظرف طارئ», «لا أملك المبلغ المطلوب للمطعم», «أخرى») → «بانتظار العمليات» + reason + «تراجع»; steps stay usable.
3. Ops: reassign before pickup → CA-42 withdrawn; after → F-CA-16; or resolve → «تراجع».
4. Failed → CA-42 outcome: food «الطعام يبقى معك» / «أعِد الطعام إلى المطعم» / «أتلف الطعام» + pay or charge; custody may go negative → «لك عند المكتب {المبلغ}», repaid the same day.
5. «لا أملك المبلغ المطلوب للمطعم» feeds K1.

### F-CA-18 Emergency — F10, Pr1, Pr4

1. Red «طوارئ» on every step, apart from the main button; hold 2 s with a progress ring (CA-K12); early release → «اضغط مطوّلاً ثانيتين» [I].
2. Android direct call (else dialer); iPhone system confirm. The command carries the latest fix or none.
3. «أُبلغت العمليات بالطوارئ وموقعك…» or the no-location variant; repeat presses only call; no number → «لم يصل رقم العمليات…».
4. Ops and owner get a critical alert + location → handover or reassignment (offline after). DoorDash uses a swipe (RPO 3.4.1); the hold serves the same goal.

### F-CA-19 Location lost — K3, F10, Pr1, Pr5

| Case                                      | Captain sees                                                                   | Ops                         |
| ----------------------------------------- | ------------------------------------------------------------------------------ | --------------------------- |
| No network, GPS works                     | CA-B1; points queued                                                           | alert after 2 min mid-order |
| Accuracy >100 m at the restaurant         | weak-GPS line + call                                                           | record arrival              |
| Permission revoked / location off, online | CA-B9 «موقعك لا يصل — شغّل الموقع لتصلك العروض» + chime + «فتح الإعدادات» (D3) | alert after 2 min mid-order |
| Points refused 2 min mid-order            | CA-B9 variant (D3)                                                             | same                        |
| Mock location                             | CA-44 / «لا تصلك عروض»                                                         | recorded                    |

### F-CA-20 Weak network — C8, Pr5

1. Feed down → CA-B1 on every screen, polling; chime once at 30 s.
2. Commands: idempotency key, backoff, «جارٍ الإرسال…», no double send. The pending queue persists across restarts; the server stays the authority, no optimistic step change (Uber persists, RPO 3.4.3).
3. Reconnect → availability, offer and active order re-read together; K states say what changed [§4.6].
4. Cached reads show «آخر تحديث {الساعة}» when stale; online-only writes (online, accept, steps) show Q, never a silent queue [RSO 2.2, 2.8].

### F-CA-21 Custody and desk — K4, F16, Pr2

1. CA-24: «عليك تسليم {المبلغ}» or «لك عند المكتب {المبلغ}»; per currency + base; «من أيام سابقة» / «من اليوم»; limit bar; entries; receipts; office hours + map.
2. Desk counts per currency → receipt at once (silent #19) → block lifts.
3. Count differs (F16, D5): the receipt shows counted vs expected per currency; «عهدتي» gets an entry «فرق عدّ في المكتب» with «اعتراض» → ticket «مشكلة في العهدة أو الأرباح» (Shipsy, RPO 3.3.5).
4. Reminders: CA-43, 22:00 push, block on next «متصل», cutoff and grace lines.

### F-CA-22 Earnings and Thursday — K4, K5, Pr2

1. CA-21: «رصيدك المستحق: {المبلغ}», «موعد القبض: الخميس {التاريخ}», today/week (earnings, orders, online hours), every order by part, bonuses, charges, instalments, payouts, carried negative balance explained.
2. Thursday: custody to zero, instalments, payout → #20 → CA-23 → «مشاركة كصورة».

### F-CA-23 to F-CA-29 Other screens

- **Performance (§11):** CA-50 acceptance % + last 50 offers (<70% warning, also on Home), on-time, cancellations 90 d, hours, rating, violations with ladder step → CA-51 (text + photo) → ticket; #25, #30.
- **Profile (§12):** CA-53 read-only + «طلب تعديل» → CA-60 prefilled; CA-54 «ساري / ينتهي قريباً / منتهي», «رفع نسخة جديدة» (old stays valid while pending), #27 + CA-B6 at 30 days, expired required → block; CA-55 phases, kit, deposit, instalments, contract scan; CA-56; pay table + «احسب أجري».
- **Support (§13, §7.6):** CA-59 call, WhatsApp, report → CA-60 → «استلمنا بلاغك T-{رقم}»; «بلاغاتي»; CA-61 «الرسائل» newest first with unread marks, #24 lands here; announcements also as CA-B7 until read or expired [I].
- **History (§9.13):** CA-52 by business day, range up to 1 year, «عرض المزيد»; detail without customer name, phone or exact address (CA-K8).
- **Device check (§4.5):** CA-58 8 checks with fix buttons and brand screenshots; locked-screen test offer «سمعت الصوت» / «لم أسمع»; re-read at every open and «متصل»; failure → CA-B4, never blocks. Full-screen check failing explains that the heads-up still rings (D7). Permissions in context with «ليس الآن» (RSO 3.1–3.4): notifications and location at the first «متصل», call at the device check.
- **Platform (§4.2, §4.8):** forced update CA-07 (an active order finishes first); suggested update CA-B8; maintenance CA-07 for all but an active order, the server sets the others offline (D2); new terms CA-08 before next «متصل»; emergency stop CA-B2 «المنصة متوقفة مؤقتاً…» + chime on start and end.
- **Settings (§10.5):** CA-57 max pickup, carried currencies, link to CA-58; during an order both disabled «يمكنك التغيير بعد انتهاء الطلب» (D8c).

## State tables

Cells: what shows · action. n/a codes per table in its last line.

**CA-01 / CA-07 / CA-08**

| Code   | CA-01 Starting                            | CA-07 Update / maintenance         | CA-08 Terms                          |
| ------ | ----------------------------------------- | ---------------------------------- | ------------------------------------ |
| L      | logo + spinner <10 s                      | —                                  | spinner                              |
| C      | —                                         | message + «تحديث» / return time    | text + «أوافق»                       |
| O      | after 10 s «لا يوجد اتصال…» + «حاول الآن» | last platform read                 | cached, «أوافق» needs a connection   |
| Q      | —                                         | —                                  | «جارٍ الإرسال…»                      |
| X      | «تعذّر الاتصال بالخادم» + retry           | —                                  | retry                                |
| K      | —                                         | clears → route by session          | `terms_outdated` → «صدرت نسخة جديدة» |
| D-role | → CA-05/06                                | —                                  | `applicant` → CA-10                  |
| T      | → CA-06                                   | —                                  | → CA-06                              |
| S      | redirect                                  | —                                  | Home / application step 4            |
| Domain | active order → CA-32                      | active order → stays on CA-32 (D2) | —                                    |

n/a: R, P, E0–E2, V, D-os.

**CA-02 to CA-06 sign-in**

| Code   | CA-03 Phone                                       | CA-04 Code                                                             | CA-02 / 05 / 06                      |
| ------ | ------------------------------------------------- | ---------------------------------------------------------------------- | ------------------------------------ |
| C      | field, picker, «إرسال الرمز»                      | 6 boxes, paste, «إعادة الإرسال بعد {s} ث»                              | two buttons / notice + action        |
| V      | invalid number; `not_on_whatsapp`; rate countdown | `wrong_code` + attempts; resend 60 s                                   | —                                    |
| Q      | «جارٍ الإرسال…»                                   | «جارٍ التحقق…»                                                         | —                                    |
| X      | `unavailable` → ops code + call; network          | `code_expired`, `attempts_used` → new code                             | —                                    |
| XF     | `daily_limit` + support                           | —                                                                      | `contract_ended`, `app_check_failed` |
| D-role | `not_registered` → CA-05 + «انضم ككابتن»          | `active_order_elsewhere` → CA-05                                       | CA-06                                |
| O      | button off «لا يوجد اتصال» [I]                    | same                                                                   | —                                    |
| S      | → CA-04                                           | → CA-10 / 12 / Home / CA-32                                            | → CA-02                              |
| Domain | —                                                 | ops-code hint «أدخل رمز الدخول الذي أعطتك إياه العمليات للرقم {phone}» | —                                    |

n/a: L, R, P, E0–E2, K, D-os, T.

**CA-10 to CA-13 joining**

| Code   | CA-10 Form                                                | CA-11 Document                                  | CA-12 Status             | CA-13 Tour      |
| ------ | --------------------------------------------------------- | ----------------------------------------------- | ------------------------ | --------------- |
| L      | spinner                                                   | —                                               | spinner                  | —               |
| C      | stepper at `firstOpenStep`                                | capture options                                 | stage, to-do, history    | 5 pages + setup |
| P      | zones fail → retry [I]                                    | —                                               | stage name only          | —               |
| E0     | no application → step 1                                   | —                                               | —                        | —               |
| O      | step save off [I]                                         | upload waits, photo kept [I]                    | cached + «آخر تحديث» [I] | save waits      |
| Q      | «جارٍ الحفظ…»                                             | «جارٍ الرفع…»                                   | —                        | —               |
| X      | «إعادة المحاولة»                                          | retry, photo kept                               | retry                    | —               |
| V      | field codes inline; `too_many_uploads` → wait             | blur/dark → «أعد التصوير»; `upload_*` → re-pick | —                        | max pickup      |
| D-os   | camera denied → file picker or rationale [I]              | same                                            | —                        | —               |
| K      | `application_submitted` → CA-12; `already_captain` → Home | `document_not_needed` → refresh                 | —                        | —               |
| S      | → CA-12                                                   | «بانتظار التحقق»                                | «مفعّل» → CA-13          | → Home          |
| Domain | `missing[]` → jump                                        | «مرفوض: {السبب}» + «رفع نسخة جديدة»             | 7 stages; `reapply_wait` | —               |

n/a: R, E1, E2, XF, D-role, T.

**CA-20 Home**

- **L:** skeleton; switch disabled [I]
- **R:** values kept + «يتحدّث…» [I]
- **C offline:** «غير متصل»; custody group («عليك تسليم» / «لك عند المكتب»); earnings group («أرباح اليوم», «طلبات اليوم», «نسبة القبول»); limit bar · «متصل»
- **C online:** «متصل متاح» + same groups + peak line · «غير متصل»
- **C busy:** large order card (step, money figure) + CA-47 · «افتح الطلب»
- **P:** a failed block hidden behind «إعادة المحاولة» [I]
- **E0:** zeros + «لا طلبات اليوم بعد» [I]
- **O:** CA-B1; cached «آخر تحديث»; «متصل» disabled «لا يوجد اتصال»
- **Q:** switch «جارٍ الإرسال…», locked
- **X:** «تعذّر الاتصال بالخادم» + «إعادة المحاولة»
- **D-os:** location denied/off → rationale + «فتح الإعدادات»; notifications denied → CA-B4
- **D-role:** contract ended → CA-05; suspended → reason + «اعتراض», switch off
- **K:** Ops changed state → re-read, reason line, chime
- **T:** → CA-06
- **S:** online: «متصل متاح» + CA-S1
- **Domain:** blocked (CA-B3 + CA-44); no offers + reason; remit-by; grace; 3 unanswered; last order own/imposed; new terms → CA-08; peak → CA-56; acceptance <70% → CA-50; banners B2, B4–B9

n/a: E1, E2, V, XF.

**CA-30 Offer** (CA-31 outside the app)

- **C:** pay, peak, waiting note, pay to restaurant, collect, restaurant, neighbourhood, prep, map, ring · «قبول» / «رفض»
- **P:** map failed → distances only; pay null → «الأجر غير متاح»; prep null → «جاهز»
- **O:** CA-B1 over it; ring to `expiresAt`; the answer queues
- **Q:** «جارٍ الإرسال…», both locked; may outlast expiry
- **X:** notice, offer stays, ring continues · retry
- **K:** gone → «لم يعد العرض متاحاً» (silent); `captain_not_eligible` → «لم تعد هذه العروض متاحة لك الآن» [I]; mock text
- **D-os:** full-screen denied → heads-up + loop; notifications denied → in-app + CA-B4; iPhone silent switch (CA §18 #2)
- **T:** → CA-06
- **S:** → CA-32 step 1, ring stops
- **Domain:** expired «انتهى العرض» + count; declined; manual badge; above-max warning; handover; locked screen (CA-31)

n/a: L, R, E0–E2, V, XF, D-role.

**CA-32 Active order** (with CA-35, 36, 40, 46, 47)

- **L:** cold start: cached order at once + «يتحدّث…»; else skeleton [I]
- **C:** 4-step progress (right to left), card over the map, main button (full width, ≥64 dp, bottom), «مشكلة», «طوارئ», lasting event line
- **P:** route failed → straight line «تقريبي», retry 30 s; tiles failed → text address; no restaurant phone → call hidden
- **O:** CA-B1; step commands → Q; location queued; values from cache
- **Q:** main button «جارٍ الإرسال…», locked; others usable
- **X:** refusal sentence above the main button until the next action [I]
- **K:** `order_state_changed` / `unknown_order` / `no_active_order` → re-read, say what changed
- **D-os:** location denied → sheet, steps blocked; call denied → dialer
- **T:** → CA-06; after release, same step on the new phone
- **S:** chime + next step

n/a: R, E0–E2, V (on CA-33), XF, D-role.

Domain states (`CA-32·id`):

- **d1a** step 1, preparing: «قيد التحضير — جاهز بعد {د} د»; `placed` → «بانتظار قبول المطعم» [I]
- **d1b** ready: «جاهز» + chime #5
- **d1c** outside 150 m: button off «اقترب من المطعم لتأكيد الوصول»
- **d1d** inside 150 m: banner «هل وصلت إلى المطعم؟» + chime
- **d1e** accuracy >100 m: weak-GPS line · «اتصال بالعمليات»
- **d1f** Ops recorded arrival: «سجّلت العمليات وصولك» → step 2
- **d2a** at restaurant: «تنتظر منذ {د} د», checklist
- **d2b** waiting pay: «بدأ احتساب أجر الانتظار»
- **d2c** all ticked: «ادفع للمطعم: {المبلغ}» · «دفعت للمطعم واستلمت الطلب»
- **d2d** item report open: «بانتظار تعديل الطلب من العمليات», payment off
- **d2e** edit unacknowledged: «بانتظار تأكيد المطعم للتعديل»
- **d2f** edited: changes, new amounts, settle-in-person line · re-tick
- **d2g** `pickup_pending`: «بانتظار تأكيد المطعم» + 60 s
- **d2h** amount refused: restaurant's amount, lines editable · resend
- **d2i** incomplete: ticks reset · re-tick
- **d2j** re-delivery: «لا تدفع شيئاً» + «إعادة توصيل مجانية» badge [I]
- **d3a** picked up: customer block · «وصلت»
- **d3b** inside 200 m: suggestion banner + chime
- **d3c** outside 200 m: «وصلت» opens away reasons
- **d3d** dispute after pickup: event line
- **d3e** collect lowered: new amount + event line
- **d3f** time changed: new value + «تغيّر»
- **d4a** at door: customer block, door panel · «الدفع والتسليم» → CA-33
- **d4b** ping cooldown: next ping time, remaining
- **d4c** customer answered: answer text
- **d4d** 15 min + 3 pings: «الزبون لا يستجيب» enabled
- **d4e** ops reviewing: «العمليات تراجع الطلب — انتظر تعليماتهم»
- **d4f** ops wait: «العمليات: انتظر الزبون. {الرسالة}» (lasting)
- **c1** can't complete open: «بانتظار العمليات» + reason + «تراجع»
- **c2** emergency sent: sent text / no-location variant
- **c3s** handover searching: «تبحث العمليات عن كابتن…»
- **c3** handover giving (CA-35): receiver's name, live map, call
- **c4** handover receiving (CA-36): route to giver, «لا تدفع شيئاً» · confirm within 200 m
- **c5** awaiting collection: outcome + «اقبض {المبلغ}» → CA-34
- **c6** last order on: CA-47 «لن تصلك طلبات جديدة»
- **c7** emergency stop: CA-B2; order continues
- **c8** test order: «طلب تجريبي» badge [I]
- **bar** any other screen: CA-46 → CA-32

**CA-33 Payment / CA-34 Collect**

- **C:** amount due + equivalents, received lines, change, tip, live net check · «تم التسليم»
- **O:** cached amount «آخر تحديث»; send queues, lines kept
- **Q:** «جارٍ الإرسال…», lines locked
- **V:** empty received; change > received; `invalid_lines`/`amount_mismatch`; `currency_not_accepted` «هذه العملة غير مقبولة لهذا الطلب» [I]
- **X:** network/5xx → retry, same key
- **K:** `amount_due_changed` → «تغيّر المبلغ المطلوب إلى {المبلغ}», recheck
- **S:** → CA-41
- **Domain:** shortfall → CA-38 (incl. «لا يوجد باقٍ»); overpaid → change; away → reasons; reason list gone → «اختر مجدداً»; CA-34 «بانتظار تسجيل التحصيل»; `captain_pay_unset` → «تعذّر احتساب أجرك — اتصل بالعمليات» [I]

n/a: L, R, P, E0–E2, XF, D-os, D-role; T as CA-32.

**Sheets and cards**

- **CA-37:** call, WhatsApp (hidden without number), quick reason, can't complete; K/X `order_state_changed` → close, re-read; S «استلمنا بلاغك»
- **CA-38:** list from Content (L, X retry) + note for «أخرى»; K/X `reason_note_*` V; `unknown_reason` reload; S closes
- **CA-39:** lines per currency + note; K/X `pickup_already_disputed` «فُتح بلاغ من قبل»; `no_difference`, `lines_required` V; S ticket
- **CA-40:** hold 2 s with ring; K/X no number / no location variants; S sent
- **CA-41:** pay parts, custody change, due today; S «استمر» / «إنهاء العمل»
- **CA-42:** cancelled / withdrawn / outcome / handed over; K/X ack refused → notice, card stays; S next state «أصبحت غير متصل» / «متصل متاح» [I]
- **CA-43:** amount, office hours, map; S «حسناً»
- **CA-44:** one row per block + next step; K/X unknown → generic; S cleared rows removed live [I]
- **CA-45:** amount + «بلا حد»; K/X `invalid_max_pickup`, `not_in_base_currency` V; `active_order` K; S continues going online

Q on all: «جارٍ الإرسال…».

**Money CA-21 to CA-24**

| Code   | CA-21 Earnings                               | CA-22/23 Statements                           | CA-24 Custody                                                      |
| ------ | -------------------------------------------- | --------------------------------------------- | ------------------------------------------------------------------ |
| L      | skeleton [I]                                 | spinner                                       | spinner                                                            |
| C      | balance, Thursday, today/week, orders, lines | list; detail, net paid, share                 | sentence, per currency, limit, entries, receipts, office           |
| P      | section retry [I]                            | —                                             | no office hours → text only                                        |
| E0     | «لا أرباح بعد»                               | «لا كشوف»                                     | «لا إيصالات», «لا حركات»                                           |
| O      | cached + «آخر تحديث» [I]                     | same                                          | same                                                               |
| X      | retry                                        | `unknown_statement` «لم يُعثر على هذا الكشف.» | retry                                                              |
| S      | —                                            | share sheet / failure notice                  | —                                                                  |
| Domain | negative carried; charge reason; payout      | first statement «حتى …»                       | negative; old vs today; grace; «فرق عدّ في المكتب» + «اعتراض» (D5) |

n/a: R, E1, E2, Q, V, XF, D-os, D-role, K; T → CA-06.

**Lists and read-only** (CA-25, 50, 52–56, 59, 61–63): L spinner/skeleton; R pull to refresh [I]; O cached + «آخر تحديث» + CA-B1 on pushed screens; X «إعادة المحاولة»; T → CA-06; CA-46 and CA-30 on top.

| Screen   | E0 / E1                                                                 | P                             | Domain                                                            |
| -------- | ----------------------------------------------------------------------- | ----------------------------- | ----------------------------------------------------------------- |
| CA-50    | no offers / on-time / violations                                        | rating retry                  | <70% warning; violations; appeal state                            |
| CA-52    | «لا طلبات بعد»; E1 «لا طلبات في هذه الفترة» + clear; `invalid_period` V | «عرض المزيد» retry            | outcomes                                                          |
| CA-53    | no pay table                                                            | per section                   | calculator                                                        |
| CA-54    | —                                                                       | —                             | valid / expiring / expired / pending / rejected; camera rationale |
| CA-55    | no contract / kit                                                       | scan                          | phases                                                            |
| CA-56    | «الذروة متوقفة»                                                         | —                             | window now                                                        |
| CA-59    | «لا بلاغات»                                                             | no ops number → button hidden | ticket statuses, replies                                          |
| CA-61    | «لا رسائل»                                                              | —                             | unread; expired announcement                                      |
| CA-62/63 | FAQ empty                                                               | `contentFailed`               | —                                                                 |

**Forms CA-51, CA-57, CA-60**

| Code | CA-51 Appeal                           | CA-57 Settings                                                             | CA-60 Report                              |
| ---- | -------------------------------------- | -------------------------------------------------------------------------- | ----------------------------------------- |
| L    | —                                      | per section                                                                | types                                     |
| V    | text required; `too_many_uploads` wait | `invalid_max_pickup`, `not_in_base_currency`, `invalid_carried_currencies` | `reason_note_required`, `too_many_photos` |
| Q    | «جارٍ الإرسال…»                        | «جارٍ الحفظ…»                                                              | «جارٍ الإرسال…»                           |
| X    | send/photo failed, input kept          | «تعذّر الحفظ»                                                              | photo / types retry                       |
| D-os | camera denied → rationale [I]          | —                                                                          | same                                      |
| K    | `already_appealed` → status            | `active_order` → disabled «يمكنك التغيير بعد انتهاء الطلب»                 | order gone / type changed                 |
| S    | «استلمنا اعتراضك» → «بلاغاتي»          | saved, «يطبّق على العرض التالي»                                            | «استلمنا بلاغك T-{رقم}»                   |

n/a: R, P, E0–E2, O (as Q), XF, D-role; T → CA-06.

**CA-58 Device check:** L reading; C 8 rows (status, explanation, screenshots, fix) + test offer; E0 unsupported device → explanation; O check 7 fails «الخادم غير متصل»; X read/save failed; D-os each check's settings link; test «سمعت الصوت» / «لم أسمع» re-asks confirmed checks; full-screen denied → «سيصلك العرض كإشعار منبثق مع رنين» (D7); S «حفظ نتيجة الفحص», failure → CA-B4.

**Banners**

- **B1** feed not live: live (+ «عاد الاتصال» 2 s [I])
- **B2** emergency stop: stop ends
- **B3** known `online_blocked` block: block clears
- **B4** device check fails: passes
- **B5** custody ≥80%: below 80%
- **B6** required document ≤30 days: replaced / expired → B3
- **B7** ops announcement: read / expiry
- **B8** newer version: dismissed per run
- **B9** location revoked / off / refused 2 min: fixed

## Coverage

⚠ = designed here, not yet built or awaiting a follow-up; ❌ = no landing today.

| Part                           | ✅  | ⚠   | ❌  |
| ------------------------------ | --- | --- | --- |
| CA spec sections               | 36  | 26  | 0   |
| Statuses, sub-states, timers   | 46  | 6   | 0   |
| Error codes (captain audience) | 25  | 17  | 0   |
| Pushes and realtime            | 20  | 6   | 6   |
| **All**                        | 127 | 55  | 6   |

Spec sections ⚠:

- §4.3 location warning; §9.6 200 m suggestion; §4.6 persistent queue, Apple Maps choice → build CA-B9, d3b, queue, map choice.
- §4.4, §18 #2 #3 #6 locked-phone offers → D7 field test, Apple Critical Alerts.
- §4.5 / §5.5 device-check timing and screenshots → build per D8a.
- §4.8 maintenance; #33 → D2 server change.
- §4.9, §5.1 sign-in screens → build CA-02 to CA-06.
- §5.3 guide frame, PDF; §5.4 office map; §12 contract scan → build.
- §6.2 own order route, bar everywhere → build per D1.
- §6.3 B3, B7 → build.
- §7.2 document expiry while online → D8b server reason.
- §7.6, §13 «الرسائل» → build CA-61.
- §8.2 offer map and ring → build.
- §9.7 no change at the door → D4 reason.
- §9.10 time marker, settle-in-person line; §9.10.1 live map → build.
- §10.1–10.4 desk difference → D5 /spec.
- §10.5 settings during an order → D8c server refusal + app.
- §10.6 earnings beyond this week → build.
- §14 five landings → D8e.

Statuses and timers ⚠: `placed` captain text (I); GPS stale 2 min and location lost (CA-B9); test-order and re-delivery badges (I, need CA text); sign-in timers (screens missing).

Error codes ⚠: sign-in codes (`not_on_whatsapp`, rate codes, `daily_limit`, `unavailable`, code errors, CA-05 refusals, 401) → build CA-02 to CA-06; `too_many_uploads` → designed wait; `already_captain`, `captain_not_eligible`, `invalid_location`, `currency_not_accepted`, `unknown_captain` → own texts; `online_blocked` office map and «اعتراض» → CA-44; `active_order` in settings → D8c; `captain_pay_unset` → config check; idempotency codes and bare 400 → generic X + log.

Pushes ⚠/❌: #3, #18, #26 no target, #14 and #21 `earnings` unmapped, #24 and realtime `captain.message` no screen, #32 and session disconnect 4501 no screen, #12 and #21 templates never sent, #11 default phone sound on push channels, #33 maintenance → D8e mapping, CA-61, CA-06, D2, own channel sounds.

**Build gaps:** every «differs» or «missing» row of the screen map, plus the global offer layer, the persistent command queue, the lasting event line, the unhandled codes above and own push channel sounds.

## Decisions (owner, 2026-12-02)

- D1 Active order: own full-screen route (map + step card over it), opens on accept and app open; large card on Home; bar «الطلب الجاري — الخطوة {n}» on every other screen, pushed ones included.
- D2 Maintenance: follow CA §4.8; blocking for all but a captain with an active order; the server stops offers and sets the others offline.
- D3 «موقعك لا يصل» red banner + chime + «فتح الإعدادات» when the phone knows the cause.
- D4 No change at the door: add «لا يوجد باقٍ» to the shortfall reasons (Content-editable); measure weekly against C4.
- D5 Desk difference: receipt counted vs expected, «فرق عدّ في المكتب» entry in «عهدتي», «اعتراض» → ticket; via /spec.
- D6 Wrong address in V1: call, away reason, urgent ticket «العنوان خاطئ»; review C2 at two weeks.
- D7 Heads-up + looping alarm is the normal Android 14+ path; the owner applies to Apple for Critical Alerts now; field test in Azaz.
- D8a Device check at the end of the activation tour (before the first «متصل» if skipped).
- D8b An expiring document stops offers while online.
- D8c Money settings disabled during an order, with the reason.
- D8d Prep or promised time change: silent, «تغيّر» marker.
- D8e Landings: #3, #18, #26 → Home; #14, #21 → «أرباحي»; #24 → «الرسائل»; send or drop #12 and #21.
- D8f Offer «قبول» full width, ≥64 dp.
- D8g No decline reason in V1; K1 read from above-max offers, overrides and «لا أملك المبلغ المطلوب للمطعم».
- Global offer layer over every screen; lasting order event line on CA-32; pending-command queue persisted across restarts.

## Follow-ups

- D2: server stops offers and sets online captains without an order offline with a maintenance reason (platform settings, captain availability); CA §7.2 note.
- D3: CA §4.3 add the captain's location warning and CA-B9 to §6.3.
- D4: CA App. C add «لا يوجد باقٍ»; weekly measure in 01-research K4/C4 plan; customer door text per customer D8.
- D5: /spec desk count difference: CA §10.3, AP §9.10.3, custody and ledger modules (shared with admin AM D-1).
- D6: two-week C2 review on the pilot plan; F14 stays in the backlog.
- D7: owner applies for Apple Critical Alerts; check Play full-screen policy at submission; Azaz field test (CA §18 #2, #3, #6).
- D8a: align CA §4.5 and §5.5.
- D8b: server adds the `document_expired` no-offers reason and stops offers (captain availability); CA §7.2.
- D8c: server refuses carried-currency changes during an order (CA §10.5, §15).
- D8d: CA §9.10 add the «تغيّر» marker; §14 unchanged.
- D8e: map push targets #3/#18/#26, #14/#21, #24 (notifications module); owner picks send or drop for #12 and #21 (CA §14).
- D8f: CA §8.2 accept button size.
- D8g: 01-research K1 measure without decline reasons (CA §8.3).
- Event line: CA §9.1 lasting line for chimed events. Queue: CA §4.6 persistent pending command.
- Texts to settle: handover and withdrawal wording CA vs AP §10; `placed` captain text; test-order and re-delivery badges; tour, profile and push texts "ours, to confirm" (phase 5).
- Push channels `chime` and `cancellation` need their own sounds (notifications, apps/captain).
- WhatsApp delivery status on CA-04 needs its server slice (backlog).

## Sources

- Specs: CA §1–§19 and App. A–C; AP §9.3.2, §9.10.3, §10; RA §8.9; architecture §8.3; [`01-research.md`](01-research.md), [`02-definition.md`](02-definition.md).
- Couriers: [Wolt cash orders](https://sites.google.com/wolt.com/websiteforcourierpartners/home/important-information/delivery/cash-orders) (n.d.); [Uber optimistic mode](https://www.uber.com/blog/driver-app-optimistic-mode/) (2018-11-28); [Swiggy partner app](https://blog.swiggy.com/?p=7950) (2019-04-08); [Uber trip requests](https://www.uber.com/us/en/blog/more-choice-on-trip-requests/) (2022-02-10); [Uber cash trips](https://www.uber.com/jp/en/deliver/basics/making-deliveries/cash-trips/) (n.d.); [DoorDash SafeDash](https://techcrunch.com/2021/11/03/doordash-rolls-out-safedash-an-in-app-security-toolkit-for-delivery-people-on-the-platform/) (2021-11-03); [Deliveroo rider check-in](https://help.deliveroo.com/en/articles/9658441-what-is-rider-check-in) (2026-03-27); [DoorDash customer unavailable](https://help.doordash.com/en-au/dashers/article/how-to-complete-a-delivery-when-the-customer-is-unavailable) (n.d.); [Shipsy COD reconciliation](https://knowledge.shipsy.ai/help/finance-operations-advanced/finance-operations-cod-reconciliation--ydbs7byp) (n.d.).
- Platform: [Android 14 full-screen intents](https://developer.android.com/about/versions/14/behavior-changes-14), [FSI limits](https://source.android.com/docs/core/permissions/fsi-limits) (n.d.); network, permission and deep-link sources in [`03-flows.md`](03-flows.md).
