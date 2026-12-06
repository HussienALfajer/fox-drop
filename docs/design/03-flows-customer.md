# Phase 3: Customer app flows

Approved by the owner on 2026-12-02. Shared rules (state codes, tags, marks, rules for every surface) in [`03-flows.md`](03-flows.md); sources at the end. Spec: CU (`docs/product/v1/customer-app/`).

> Phase 5 (2026-12-06) changed the layout of home, the restaurant page, the item (a full page) and the cart (one screen with the checkout): [`05-direction.md`](05-direction.md) wins over this page there.
>
> Phase 4 (2026-12-02) changed some of this: the home layout and its active-order card, search, the cart line actions, the checkout review sheet and «إرسال الطلب», and a map for the whole order. The owner's decisions are in [`04-wireframes.md`](04-wireframes.md) and win over this page where they differ.

## Screen map

Status: built (unstyled, matches spec), differs, missing, built-only.

| ID    | Screen                                   | Spec       | Status     | Note                                                 |
| ----- | ---------------------------------------- | ---------- | ---------- | ---------------------------------------------------- |
| CU-01 | Starting (session read)                  | —          | built-only | Invisible under 1 s                                  |
| CU-02 | First location «أين نوصل طلبك؟»          | §7.1, §4.4 | differs    | Asked every launch; first open only (D3)             |
| CU-03 | Coming soon «قريباً في منطقتك» + vote    | §7.2       | built      | A home body state                                    |
| CU-04 | Map pin                                  | §7.4       | built      | Confirm at zoom ≥ 16                                 |
| CU-05 | Home (tab «الرئيسية»)                    | §8.1       | differs    | No tab bar; header re-locates                        |
| CU-06 | Address picker (sheet)                   | §7.1       | missing    | Radio list in checkout only                          |
| CU-07 | Category page                            | §8.2       | built      |                                                      |
| CU-08 | Banner restaurant list                   | §8.1       | built      |                                                      |
| CU-09 | Search (tab «البحث»)                     | §8.3       | differs    | Only from a home tile                                |
| CU-10 | Suggest a restaurant                     | §8.3       | built      | Limits 60/200 not in spec                            |
| CU-11 | Restaurant page                          | §9.1–9.5   | differs    | No sticky category bar                               |
| CU-12 | Item sheet (add, edit)                   | §9.4       | built      |                                                      |
| CU-13 | Opening hours (sheet)                    | §9.1       | built      |                                                      |
| CU-14 | Price parity (dialog)                    | §9.5       | built      |                                                      |
| CU-15 | Price report                             | §9.5       | differs    | Guest sent home, not to sign-in                      |
| CU-16 | Cart                                     | §10.1–10.2 | built      | Quote error not shown                                |
| CU-17 | Checkout                                 | §10.3–10.7 | differs    | Guest confirm silent; no «إضافة عنوان»               |
| CU-18 | Sign-in: phone                           | §5.2       | missing    | Removed 2026-11-27 (D2)                              |
| CU-19 | Sign-in: code                            | §5.2       | missing    | D2                                                   |
| CU-20 | «أكمل بياناتك»                           | §5.3       | built      | Unreachable without sign-in                          |
| CU-21 | Order screen, live mode                  | §11        | differs    | One screen with CU-22 (D5)                           |
| CU-22 | Order screen, finished mode              | §12.3      | differs    | D5                                                   |
| CU-23 | Active-orders list                       | §6.1       | missing    |                                                      |
| CU-24 | Report a problem                         | §12.2      | built      | No sign-in guard                                     |
| CU-25 | «طلباتي» (tab)                           | §12.3      | differs    | Guest redirected home                                |
| CU-26 | «حسابي» (tab)                            | §13        | differs    | Guest redirected home                                |
| CU-27 | «بياناتي»                                | §13        | built      |                                                      |
| CU-28 | «عناويني»                                | §7.3       | built      |                                                      |
| CU-29 | Address form                             | §7.3       | built      |                                                      |
| CU-30 | «المفضلة»                                | §9.6       | built      |                                                      |
| CU-31 | «أكوادي»                                 | §12.4      | built      |                                                      |
| CU-32 | «الإشعارات»                              | §13        | built      |                                                      |
| CU-33 | Help, FAQ                                | §13        | built      |                                                      |
| CU-34 | Terms (read, accept)                     | §13, §4.7  | built      |                                                      |
| CU-35 | Delete account                           | §5.6       | built      |                                                      |
| CU-36 | Blocking: forced update, maintenance     | §4.2, §4.7 | differs    | No version, no return time                           |
| CU-37 | Not found «الصفحة غير موجودة»            | —          | built-only | Also a 404 restaurant                                |
| CU-38 | Door ping (full screen)                  | §11.7      | built      | Over the order screen                                |
| CU-40 | Cancel order (sheet)                     | §11.4      | built      |                                                      |
| CU-41 | Order help (sheet)                       | §11.5      | differs    | Missing «تريد تغيير العنوان؟»                        |
| CU-42 | Rating (sheet)                           | §12.1      | built      | Once per order per phone                             |
| CU-43 | Other-restaurant cart (dialog)           | §10.1      | built      |                                                      |
| CU-44 | Replace cart (dialog)                    | §12.3      | built      | Confirm reads «متابعة»; label the action             |
| CU-45 | Code replace (dialog)                    | §10.4      | built      |                                                      |
| CU-46 | «الأكواد المتاحة لك»                     | §10.4      | built      | Inline                                               |
| CU-47 | Far pin (dialog)                         | §7.5       | built      |                                                      |
| CU-48 | Notification permission (first order)    | §4.4       | built      |                                                      |
| CU-49 | Office (sheet, dues)                     | §5.5       | differs    | External map link                                    |
| CU-50 | Sign out everywhere (confirm)            | —          | built-only | Kept                                                 |
| CU-51 | Delete address (confirm)                 | §7.3       | built      |                                                      |
| CU-52 | Sign-in reason line                      | §5.1       | missing    | Strings exist                                        |
| CU-60 | Bottom bar, 4 tabs                       | §6.1       | missing    |                                                      |
| CU-61 | Floating cart (count + items value)      | §6.1       | missing    | App-bar line count instead                           |
| CU-62 | Active-order bar                         | §6.1       | differs    | Home only, stale                                     |
| CU-63 | Suggested-update banner                  | §4.2       | built      |                                                      |
| CU-64 | Emergency-stop banner                    | §6.2 #2    | built      |                                                      |
| CU-65 | Account-state banner                     | §6.2 #3    | differs    | Home only; above emergency stop                      |
| CU-66 | Outside-hours banner + disabled ordering | §6.2 #4    | missing    | Checkout problem only                                |
| CU-67 | Terms-pending banner                     | §6.2 #5    | built      |                                                      |
| CU-68 | Outside-zones banner                     | §6.2 #6    | differs    | Home body (CU-03), acceptable                        |
| CU-69 | No-internet bar                          | §6.2 #7    | differs    | Home and restaurant only                             |
| CU-70 | Notifications-off banner                 | §4.4       | built      |                                                      |
| CU-71 | Order banners (see CF-12)                | §11.6      | differs    | Captain-changed text missing                         |
| CU-72 | Guest invitation                         | §5.1       | missing    | Strings exist                                        |
| CU-73 | Snackbar                                 | —          | built-only | Own-action outcomes only, never a state's only trace |

Counts (65): built 34, differs 18, missing 9, built-only 4.

```mermaid
flowchart TD
  L[CU-01] --> G{Point stored?}
  G -- no --> FL[CU-02 First location] --> ZC{Zone check}
  FL --> PIN[CU-04 Pin] --> ZC
  G -- yes --> HOME
  ZC -- served --> HOME[CU-05 Home]
  ZC -- none / outside --> CS[CU-03] --> PIN
  subgraph Tabs[CU-60]
    HOME
    SRCH[CU-09 Search]
    ORD[CU-25 طلباتي]
    ACC[CU-26 حسابي]
  end
  HOME --> AP[CU-06 Picker] --> PIN
  HOME --> CAT[CU-07 / CU-08] --> REST
  HOME --> REST[CU-11 Restaurant]
  SRCH --> REST
  SRCH --> SUG[CU-10]
  REST --> ITEM[CU-12 Item]
  REST --> PAR[CU-14] --> PR[CU-15]
  FCB[CU-61 Cart button] --> CART[CU-16 Cart] --> CO[CU-17 Checkout]
  CO -- guest --> SI1[CU-18] --> SI2[CU-19] --> CO
  SI2 -- new --> CP[CU-20] --> CO
  CO -- placed --> OS[CU-21/22 Order]
  AOB[CU-62] --> OS
  AOB -- several --> AOL[CU-23] --> OS
  ORD --> OS
  OS --> SH[CU-40 / 41 / 42 / 24 / 38]
  OS -- reorder --> CART
  ACC --> PG[CU-27 … CU-35]
  BLK[CU-36] -.order readable.-> OS
```

### Owner's reference concept

The owner's reference concept (Dribbble, 2025–2026), a pizza-delivery app: mechanics only; looks wait for phase 5.

| Mechanic                     | Adopted as                                      | Clash or adjustment                                        |
| ---------------------------- | ----------------------------------------------- | ---------------------------------------------------------- |
| Floating 4-item bottom bar   | CU-60, 4 labelled tabs (§6.1)                   | No favourites tab (in «حسابي», §9.6); floating is a look   |
| Location chip, search, chips | Point chip → CU-06; Search tab; category chips  | Hero = panel banners (§8.1), cheap images (C8)             |
| Item: image, stepper, «أضف»  | CU-12, «أضف — {المبلغ}» live (§9.4)             | No nutrition data; stepper mirrors, digits do not          |
| Size picker S/M/L            | A required single-choice group                  | No special widget                                          |
| Cart steppers, delete        | CU-16 «−»/«+», «تعديل», «حذف»                   | Cart is a floating button, not a tab                       |
| Full-map tracking, call, ETA | CU-21 from `picked_up`: map, captain card, call | No map before pickup; button, not swipe (Pr4); range first |
| Confirmation screen          | CU-21 in `placed` is the confirmation           | Cash only: no "payment successful"                         |
| Cards, wallets, transfers    | —                                               | Cash only (§10.5, §17)                                     |
| Email, social login          | —                                               | Phone + WhatsApp code (§5.2)                               |
| Table reservation            | —                                               | Out of V1 (§17)                                            |
| Heavy imagery, animation     | Skeletons, logo-first cards, map on demand      | 25 MB, data cost (C8, Pr5)                                 |

## Navigation

- **Root:** CU-60 with «الرئيسية», «البحث», «طلباتي», «حسابي» from the start side, icons only with an accessibility label each (owner, 2026-12-05); never hidden or disabled for guests: the personal tabs show CU-72 (§6.1, §5.1).
- **Stacks:** one per tab, restored on reselect; tapping the active tab pops to its root; restaurant, category and banner list join the opening stack (I).
- **Bar visibility:** on tab roots and pushed screens, CU-21 included; hidden in cart → checkout → sign-in, pin, CU-36, CU-38 and the item sheet (I).
- **Cart:** CU-61 with count and items value while the cart has items, on Home, Search, CU-07, CU-08, CU-11; shows the gap to the minimum; opens CU-16 full screen, closing returns to the origin (§6.1).
- **Active order:** CU-62 directly above CU-60 on Home, Search and «حسابي»; CU-61 floats above it. «طلبك من {المطعم}: {الحالة}»; several → «{n} طلبات جارية» → CU-23; refetched on resume and order pushes (§6.1).
- **Reorder on Home:** a home section type placed by the admin panel, listing the customer's last orders; signed in only (D4).
- **Sign-in:** a detour, never a wall, from «تأكيد الطلب», heart, price report, banner code and personal tabs; returns to the exact origin with cart and checkout kept (§5.1).
- **Order placed:** switch to «طلباتي» with CU-21 on top; back → the list; the cart flow is cleared (I).
- **Back (Android, I):** pops the stack; a non-home tab root → Home; Home root → leaves. A sheet closes first. Checkout → cart, form kept; CU-18 → checkout; CU-19 → CU-18, number kept. A send in progress continues. CU-36 → leaves. CU-38 → stops the ring, the arrival banner stays.
- **External links:** none in V1 beyond pushes and in-app banners (I).

**Interrupts, highest first:** (1) CU-38 door ping, over everything including CU-36; (2) CU-36, over all but CU-21 and CU-38; (3) session ended → guest, snackbar «انتهت جلستك، سجّل الدخول من جديد» at the next signed-in action; (4) CU-34 once per terms version, not over CU-36 or CU-21; (5) one §6.2 banner on top: emergency stop → account state → outside hours → terms pending → outside zones → no internet; (6) CU-63, per run; (7) CU-73 above the bar.

**Push landings** (back stack as if entered from Home):

| Push                                   | Lands on                              | Back stack      |
| -------------------------------------- | ------------------------------------- | --------------- |
| Order #1–15, #18, outcome changes      | CU-21/22, current state (K)           | «طلباتي» → Home |
| #5 door ping                           | CU-21 + CU-38                         | «طلباتي» → Home |
| #16, #23 codes                         | CU-31                                 | «حسابي» → Home  |
| #17 ticket resolved                    | CU-22 report status (D6)              | «طلباتي» → Home |
| #19 service back, #21 dues paid        | Home (D6)                             | —               |
| #20 account blocked, unblocked, closed | Home + CU-65 (D6)                     | —               |
| #22 mass push                          | Home, restaurant, CU-31 or CU-07 (D6) | Home            |

## Flows

Money in **bold**.

### CF-01 First launch and zone check — §7.1–7.2 · C2, C6, F14 · Pr5, Pr6

1. CU-01 → point stored (D3) → CU-05, zone re-checked silently; else CU-02 «أين نوصل طلبك؟»: «استخدم موقعي الحالي», «اختر على الخريطة». No sign-in needed (U2).
2. Current location → OS permission in context → locating ≤ 15 s. Service off → «خدمة الموقع متوقفة…» + retry + map. Denied → message in place, map primary, no settings nag (D-os). No fix → «تعذّر تحديد موقعك الآن» + retry + map. Accuracy > 100 m → CU-04.
3. CU-04: pin at centre, confirm at zoom ≥ 16, else «قرّب الخريطة لتحديد موقعك بدقة».
4. Zone check: served → CU-05; none → «لا توجد مطاعم توصل إلى موقعك حالياً» + change point; outside → CU-03 + «صوّت لمنطقتك» → «شكراً، سنخبرك عندما نصل إلى منطقتك» (`inside_zone` → re-check); no server → cached home + CU-69, else XF «تعذّر الاتصال بالخادم» + retry.

### CF-02 Change the delivery point — §7.1, §7.3 · C2 · Pr3

CU-05 chip (label or neighbourhood) → CU-06: saved (default first; out of zone disabled «خارج منطقة التوصيل حالياً»), «التوصيل إلى موقعي الحالي», «اختر على الخريطة», «إضافة عنوان» (signed in). Pick → zone check → CU-05 reloads, cart kept (an uncovered restaurant → `not_covered` at checkout). Guest: location and map only.

### CF-03 Browse and search — §8 · C6, C7 · Pr2, Pr5, Pr6

1. CU-05: banners, category chips, panel sections (nearest, most ordered, new, offers, custom, reorder per D4), «كل المطاعم». Lists first, then estimates and fees (§4.5).
2. Card: logo, name, categories, rating or «جديد», **«30–40 د»**, **fee or «توصيل مجاني»**, badge «مشغول» / «متوقف مؤقتاً» / «مغلق — يفتح…», heart. Closed cards faded and last (U6).
3. Banner → restaurant, CU-07, CU-08 or CU-31 with a code (guest → CF-07).
4. CU-09: recent 10 + «مسح»; 2–50 chars, 400 ms; «المطاعم» / «الأصناف»; item rows show the restaurant and **«من …»** → CU-11 scrolled to the item; none → «لا توجد نتائج لـ «…»» + «لم تجده؟ أخبرنا» → CU-10 → «شكراً، سنحاول إضافته».
5. Offline: cached pages + CU-69 «… تعرض آخر نسخة ({n} د)»; search and categories → O with retry.

### CF-04 Restaurant, item, add — §9 · C4, R6 · Pr2, Pr3

1. CU-11: cover, logo, rating, **estimate**, **fee**, **minimum**, **free-delivery threshold**, state line, «نفس أسعار المحل» → CU-14, «أوقات العمل» → CU-13, menu search, sticky category bar.
2. States (§9.2): open, busy note, busy, paused (until, soon, message), «مغلق — يفتح {اليوم} {الساعة}», holiday; suspended → CU-37. Not open: menu browsable, add disabled with the reason.
3. CU-12: photo, description, **price**, groups «إجباري · اختر n», unavailable options disabled, stepper 1–20, note ≤ 100 (no 7+ digit runs), «أضف — **{المبلغ}**» live. Missing group → scroll + «اختر {n} على الأقل» (V). Other restaurant's cart → CU-43 «سلتك فيها أصناف من {المطعم}…» → «سلة جديدة» / «إلغاء». Same item merges, cap 20.
4. Added → sheet closes, CU-61 updates **count and value**, a brief confirmation on it; no fly-to-cart animation.

### CF-05 Cart — §10.1–10.2 · C4, C7 · Pr2

1. Lines: options, note, **line total**, «−»/«+», «تعديل» → CU-12, «حذف».
2. Line problems: «{الصنف} لم يعد متوفراً» + «حذف»; «تغيّر سعر…» + «موافق»; options → «تعديل».
3. «أضف **{المبلغ}** لتصل إلى الحد الأدنى ({الحد})» + progress; «أضف **{المبلغ}** لتحصل على توصيل مجاني» / «توصيلك مجاني».
4. «متابعة» (disabled below minimum, reason shown) → CU-17. 24 h → «انتهت صلاحية سلتك»; empty → «سلتك فارغة» + «تصفح المطاعم». Offline: editable, totals hidden «تحتاج اتصالاً لحساب المجموع».

### CF-06 Checkout — §10.3–10.6 · C2, C4, C5, C7, F2, F13 · Pr2, Pr3, Pr5

1. Open → quote; address preselected (point's saved address → saved within 200 m → unsaved point). Problems block on top, one action each (App. C).
2. Sections: (1) address: saved / current location / «إضافة عنوان»; unsaved: low accuracy → «عدّل الدبوس», «الحي» read-only, street, floor, landmark (required), contact phone (any country, D7), recipient, directions, «احفظ هذا العنوان» off; (2) note chips + note ≤ 200; (3) «سأدفع بـ»: «لم أحدد» or a currency → «ستدفع حوالي **{المبلغ}**»; (4) code (guest: «سجّل الدخول لاستخدام الأكواد» → CF-07); (5) «نقداً عند الاستلام» + «جهّز المبلغ بفئات صغيرة إن أمكن» (D8); (6) **«يصل خلال {a}–{b} د»**; (7) **items, fee or «مجاني», discount, rounding, total, equivalents**; (8) «تأكيد الطلب — **{المجموع}**», equivalents just above.
3. Validation inline, input kept, first one scrolled to. No new cost after the cart.
4. Confirm: guest → CF-07; profile incomplete → CU-20; far pin → CU-47 «النقطة تبعد {المسافة}…»; first order → CU-48; then CF-08.

### CF-07 Sign-in detour — §5.1–5.3 · C1, F1, C5 · Pr1, Pr6

```mermaid
flowchart TD
  A[Guest: confirm / heart / code / personal tab] --> P[CU-18 + CU-52 reason]
  P -- invalid / not_on_whatsapp --> P
  P -- إرسال الرمز --> S{Server}
  S -- limits --> W[Countdown, number kept]
  S -- unavailable --> U[X, try later]
  S -- sent --> C[CU-19]
  C -- wrong_code --> C
  C -- expired / attempts used --> N[Request a new code]
  C -- تعديل الرقم --> P
  C -- existing --> B[Origin, re-quoted]
  C -- new --> CP[CU-20] --> B
```

1. CU-18: reason line, country picker (+963 and +90 pinned; default per §18 item 2), E.164 number (LTR field), «إرسال الرمز».
2. `not_on_whatsapp` under the field «هذا الرقم غير مسجّل على واتساب»; `resend_wait` countdown; `hourly_limit`, `ip_limit` «طلبات كثيرة، حاول بعد {minutes} دقيقة»; `daily_limit` «… حاول غداً أو تواصل مع الدعم»; `unavailable` «تعذّر إرسال الرمز الآن، حاول بعد قليل.»; `app_check_failed` → store update.
3. CU-19 «أرسلنا الرمز إلى واتساب على الرقم {phone}»: 6 boxes, paste + Android clipboard offer, resend after 60 s, «تعديل الرقم»; valid 5 min, 5 attempts. `wrong_code` «الرمز غير صحيح. المحاولات المتبقية: {n}», input selected; `code_expired`, `attempts_used` → «اطلب رمزاً جديداً».
4. WhatsApp is the only channel (D1); C1 measured by country code (≥ 90 % green, < 80 % add a channel).
5. Existing → origin; checkout re-quotes (codes usable) and the customer confirms again (§10.7). New → CU-20 (first name 2–30, gender, terms tick; last name, birthday optional) → origin. Cart, checkout fields and pay-in currency kept.

### CF-08 Place the order — §10.7 · T, C5, C8, F2 · Pr2, Pr5

```mermaid
sequenceDiagram
  participant C as Customer CU-17
  participant S as Server
  participant R as Restaurant
  C->>S: place (idempotency key)
  Note over C: «جارٍ إرسال طلبك…», locked
  alt accepted
    S-->>R: ring «طلب جديد #…», 7 min
    S-->>C: CU-21 «بانتظار تأكيد المطعم»
  else quote_changed
    S-->>C: differences, confirm again
  else order_blocked
    S-->>C: blocker in the problems block
  else no answer
    Note over C: «تعذّر إرسال طلبك، حاول مجدداً.» same key
  end
```

1. Leaving does not cancel; offline → disabled «تحتاج اتصالاً لإرسال الطلب».
2. «احفظ هذا العنوان» saves first; failure → «تعذّر حفظ العنوان، ولم يُرسل الطلب.».
3. Success → cart cleared → «طلباتي», CU-21 `placed` is the confirmation: «أرسلنا طلبك إلى {المطعم}», **total + equivalents**, range, «إلغاء الطلب».
4. `order_blocked`: «الضغط عالٍ الآن، جرّب بعد دقائق» + «إعادة المحاولة» (F2), closed, limit, dues, code, emergency, hours, terms; `outside_zones`, `unknown_address` → address section; 400 → «تحقق من بيانات العنوان والملاحظة…».
5. Restaurant: ring on every device, «يُلغى تلقائياً خلال {د:ث}»; ops alert at 3 min.

### CF-09 Tracking — §11.1–11.3 · T, C3, F3, F5, F6, F10 · Pr1, Pr5

```mermaid
stateDiagram-v2
  [*] --> placed
  placed --> accepted: #1
  placed --> rejected: #7
  placed --> cancelled: self / 7 min / ops
  accepted --> assigned: #2 captain card
  assigned --> at_restaurant
  accepted --> ready
  ready --> picked_up: #3 map
  at_restaurant --> picked_up
  picked_up --> arrived: #4
  arrived --> delivered: #6
  picked_up --> failed: #9
  arrived --> failed
  accepted --> cancelled_ops: #8
```

| Step (fills from start) | CU-21 shows                                                    | Action           | Timer                   |
| ----------------------- | -------------------------------------------------------------- | ---------------- | ----------------------- |
| «تأكيد المطعم» `placed` | range, summary, **total + equivalents**                        | «إلغاء الطلب»    | 7 min (hidden)          |
| «التحضير» `accepted`    | «يصل حوالي {الساعة}»; captain card once assigned               | «مساعدة»         | +20, +45 late           |
| «التحضير» `ready`       | «طلبك جاهز» · «ينتظر الكابتن» / «الكابتن يستلم طلبك الآن» (D7) | «مساعدة»         | —                       |
| `pickup_pending`        | unchanged                                                      | —                | 60 s auto-confirm       |
| «في الطريق» `picked_up` | map (10 s), card over it: captain, address, «يصل حوالي»        | «اتصال بالكابتن» | —                       |
| «عند الباب» `arrived`   | «الكابتن عند الباب», **«جهّز {المبلغ}»** in every currency     | «اتصال بالكابتن» | pings 3 × 5 min         |
| «التسليم» `delivered`   | «بالعافية!»; «استلم الكابتن: …», «أعاد لك: …»; CU-42           | «قيّم طلبك»      | rating 3 d, report 24 h |

- Restaurant and captain at the same moment: ring and countdown, prep, «مع الكابتن»; the captain sees «تدفع للمطعم» and the pings.
- No map before pickup; map fails → «تعذّر تحميل الخريطة», retry after 30 s, stages stay. Position older than 1 min → «آخر تحديث لموقع الكابتن قبل {n} د» (D7).
- Captain change: card + «تغيّر الكابتن: {الاسم} في طريقه إلى المطعم» / «… يكمل توصيل طلبك» (D7). Long wait for a captain (F5): nothing new until late +20 (D7).
- Changed amount → «المبلغ المطلوب الآن». Offline: last stage, CU-69 + «آخر تحديث {الساعة}», 30 s polling, server actions disabled with the reason.

### CF-10 Cancel while `placed` — §11.4 · C5, F3 · Pr3

1. «إلغاء الطلب» (CU-21, CU-41) → CU-40: reasons (L, retry), note for «سبب آخر» ≤ 300, «نعم، ألغِ الطلب» / «لا، أبقِ الطلب» → Q → «ألغيت طلبك»; the restaurant prompt closes with a chime.
2. `order_state_changed` → refresh + «قبل المطعم طلبك قبل لحظات. لإلغائه تواصل مع الدعم.»; ended → final state; reasons changed → «تغيّرت قائمة الأسباب…»; X «تعذّر الإلغاء، حاول مرة أخرى».
3. After acceptance: CU-41 «لإلغاء الطلب تواصل مع الدعم» + «الإلغاء بعد قبول المطعم يُحتسب عليك…». After pickup: nothing (Q24). Free re-delivery: no cancel.

### CF-11 Rejected or unanswered — §11.9 · F3, F4, R1 · Pr1

«نعتذر، لم يقبل المطعم طلبك» + reason, or «لم يرد المطعم على طلبك، نعتذر» (7 min); up to 5 similar open restaurants. «صنف غير متوفر» with other lines → «اطلب بدون الأصناف غير المتوفرة» → CU-44 if the cart has items → rebuilt at current prices, «لم نضف: …» → CU-16; restaurant gone → «المطعم غير متاح حالياً».

### CF-12 Exceptions during an order — §11.6, AP §8.3 · F6, F7, F10, F11 · Pr1, Pr2

- Item unavailable (#10, F7): «المطعم أبلغ أن صنفاً في طلبك غير متوفر. سيتصل بك فريق FOX DROP الآن.» until closed.
- Ops edit (#11): «عدّلت FOX DROP طلبك. المجموع الجديد: **{المبلغ}**» + «أُضيف», «{قبل} ← {بعد}», struck «حُذف»; no approval.
- Time change (#12, F6): «يصل حوالي» updates. Late +20 (#14, F11): «نعتذر، طلبك متأخر قليلاً. نتابعه الآن.». Late +45 (#15): «تأخر طلبك، وهذا كود خصم {القيمة}…» → CU-31.
- Captain change (#13, F10): CF-09. Emergency stop (#18): delay banner. Ops cancel (#8): «أُلغي طلبك» + compensation tile → CU-31.

### CF-13 Door step and cash — §11.7–11.8 · C2, C4, C5, F12–F14 · Pr1, Pr2, Pr4

1. `arrived` → push #4 high; **«جهّز {المبلغ}»** large + equivalents + «جهّز المبلغ بفئات صغيرة إن أمكن» (D8).
2. Door ping (≤ 3, every 5 min): app open → CU-38, 30 s ring, «الكابتن عند الباب ويحاول الوصول إليك» / «… إلى {المستلم}», «أنا قادم», «سأتصل بالمستلم», «اتصال بالكابتن»; app in background → push opens CU-21 then CU-38; closed → `ring` channel. Answered elsewhere → silent close (K).
3. Cash off-app; record «استلم الكابتن: …», «أعاد لك: …». Wrong record → CF-15 «مشكلة في المبلغ أو الباقي». Shortfall → dues on CU-65.
4. No change at all (F13): `/spec` now; wrong address (F14): after pilot data (D8).

### CF-14 Delivered, rating, failed — §11.8–11.9, §12.1 · T, C3 · Pr3

1. CU-42 once: restaurant part + captain part when ratable, stars required, chips by band, comment ≤ 300 → «شكراً لتقييمك»; later from CU-22 while open. `already_rated` (send the rest), `rating_closed`, `not_ratable` → «لم يعد بالإمكان إرسال هذا التقييم».
2. Free or reduced → «لم تدفع شيئاً لهذا الطلب» or the amount; awaiting collection → «المبلغ المطلوب الآن: **{المبلغ}**».
3. Failed → «تعذّر التسليم» + outcome; `fake` → dues and block per AP (CU-65).

### CF-15 Report a problem — §12.2 · C3, F15 · Pr3

1. Within 24 h, free re-delivery included (D7): CU-24 type, lines and quantities, note (required for «أخرى», ≤ 300), ≤ 3 photos (refused camera → gallery).
2. Upload → Q → «استلمنا بلاغك T-{رقم}. سنرد عليك خلال 24 ساعة.» → CU-22 «بلاغك T-{رقم}: {الحالة}». `already_reported` → the ticket; `report_closed`; upload errors on the tile.
3. Outside the window, failed, cancelled → «تواصل مع الدعم» + call + WhatsApp. #17 → CU-22 status (D6).

### CF-16 Reorder — §12.3, §8.1 · C6 · Pr3

CU-22 «اطلب مرة أخرى» or the home reorder section (D4) → CU-44 if the cart has items → rebuilt at current prices, notes copied, code not, «لم نضف: …» → CU-16 to review.

### CF-17 Addresses — §7.3 · C2 · Pr6

CU-28: default first, out of zone marked, «تعديل», «حذف» → CU-51, «إضافة عنوان» or «يمكنك حفظ 10 عناوين كحد أقصى». CU-29: pin first, «الحي» from the zone (loading, «العنوان خارج…», error), label chips, landmark required; `outside_zones`, `address_limit`, 404 → re-read and close. Editing the browsing address moves the point; deleting it leaves the point unsaved.

### CF-18 Favourites, price parity — §9.5–9.6 · C4 · Pr2

Heart: toggles at once, reverts on failure; guest → CF-07. CU-30 empty «لا توجد مطاعم مفضلة توصل إلى هذا العنوان». CU-14 → «أبلغ عن سعر مختلف» → CU-15 (guest → CF-07): item optional, shop price, note ≤ 300, 1 photo → «شكراً، سنتحقق من السعر»; `already_reported_today` → «أرسلت بلاغاً عن هذا المطعم اليوم».

### CF-19 Codes — §10.4, §12.4 · C7 · Pr2

Banner code → CU-31 with it first, or «الكود {الكود} غير متاح لك الآن». CU-31 «متاحة» / «منتهية», «استخدم» → restaurant or home. Checkout: «تطبيق», «لديك كود يوفر عليك **…**», CU-46, CU-45, «قيمة الكود أكبر…»; refusals under the field; the order can go without it.

### CF-20 Account — §13, §5.4, §5.6 · Pr3

CU-26: «بياناتي», «عناويني», «المفضلة», «أكوادي», «الإشعارات», help (FAQ, WhatsApp, call), «انضم إلينا», terms, about, «تسجيل الخروج», «تسجيل الخروج من كل الأجهزة» (CU-50), «حذف الحساب». Guest: CU-72 + terms + help. CU-35: explanation → «إرسال رمز التحقق» → code → «تأكيد حذف الحساب» → Home as guest; `active_order` «لا يمكن حذف الحساب أثناء وجود طلب جارٍ».

### CF-21 Account states — §5.5 · C5, F13 · Pr1

Read on launch, resume and point change. CU-65 on Home, CU-16, CU-17: block (until a date or indefinite) + call, WhatsApp; dues «عليك **{المبلغ}** لـ FOX DROP…» + «موقع المكتب وساعاته» → CU-49; review stop + contact. Same text as a checkout blocker. Closed → 401 → guest. #20 → Home + CU-65.

### CF-22 Platform gates — §4.2, §4.7 · T · Pr1, Pr5

Forced update → CU-36 + version + store; maintenance → CU-36 + return time; CU-21 stays readable via CU-62. CU-63 per run. Terms → CU-34 once + CU-67 + checkout problem. Emergency stop → CU-64, ordering disabled; during an order the delay banner. Outside hours → CU-66 «FOX DROP يستقبل الطلبات من الساعة {الساعة}», «متابعة» and «تأكيد الطلب» disabled with it.

### CF-23 Notifications, offline, help — §4.3–4.5, §11.5, §13 · C3, C8 · Pr1, Pr5, Pr6

1. Permission at the first order (CU-48); refused → CU-70 on CU-21 + «الإعدادات», re-read on resume. CU-32 keeps 30 days. Foreground pushes are not shown; an order push refreshes the open order.
2. Offline: reads from cache with age; place, cancel, rate, report and address save disabled with the reason; commands retry with the same key; the order screen polls 30 s; reconnect → CU-69 goes, no toast.
3. CU-41 by status: placed → call, WhatsApp «بخصوص الطلب #{رقم}», FAQ, cancel; accepted or ready → contact + cancel rule + «تريد تغيير العنوان؟» (address cannot change, call before pickup, §11.10); after pickup and re-delivery → contact. A missing contact hides its button (P).

## State tables

Mark is built unless noted.

- **CU-02/03/04 Location:** C «أين نوصل طلبك؟» · Q «نحدد موقعك…» + cancel (I text) · D-os message + map · X service off, no fix + retry · XF server + retry · E1 no restaurants · E2 CU-03 vote · V zoom < 16 · K `inside_zone` → home (I) · map tiles fail → retry (I; §18 item 3). n/a: R, P, E0, T, S.
- **CU-05 Home:** L skeleton, lists first (§4.5; built spinner) · R pull · C chip, search, CU-62, banners, chips, sections, CU-61 · P failed section retries alone (I) · E1 · O cache + age (partial) · XF no cache + retry · guest: no reorder, heart → CF-07 · banners one on top (order differs) · CU-66 (missing). n/a: Q, V, D-os, K, T, S.
- **CU-06 Picker (I):** L · C saved, location, map, add · E0 guest or none saved · out-of-zone row disabled (§7.3) · O cached list, zone check «تحتاج اتصالاً» · limit 10. n/a: P, E1, E2, Q, V, K, T, S.
- **CU-07, CU-08, CU-30:** L skeleton · C cards · E1 «لا توجد مطاعم…» · E0 (CU-30) · O CU-08 from home cache, others X + CU-69 · X retry · T guest → CF-07 (CU-30). n/a: P, E2, Q, V, D, K, S.
- **CU-09, CU-10:** E0 recent, or «ابحث عن مطعم أو صنف» (I) · L after 400 ms · C two tabs · E1 + suggest · X retry, query kept · O «البحث يحتاج اتصالاً» + recent (I) · no point → choose · CU-10 V name, Q, S, X input kept. n/a: R, P, E2, D, K, T.
- **CU-11, CU-13, CU-14:** L cover + menu skeleton (I) · C (sticky bar missing) · R on resume · P text before images · O cache + CU-69, add allowed · XF 404 → CU-37 · §9.2 states, add disabled · not covered «هذا المطعم لا يوصل إلى هذا العنوان» (built-only, kept) · items «يتوفر غداً» / «متوفر من {الساعة}» / «غير متوفر حالياً» · CU-13 E0 «لم تُحدَّد أوقات العمل» (I). n/a: E1, E2, Q, V, D, K, T, S.
- **CU-12:** C · V group, phone run «لا تكتب أرقام هواتف…» · add blocked + reason · option «غير متوفر حالياً» · K → CU-43 · cap «الحد الأقصى 20» · edit «حفظ — {المبلغ}». n/a: L, R, P, E*, O, Q, X, D, T, S.
- **CU-15:** C · V price · D-os → gallery (I) · Q · S · K `already_reported_today` · X input kept · O disabled (I) · T guest → CF-07 (differs). n/a: L, R, P, E*.
- **CU-16 Cart:** C · E0 + «تصفح المطاعم» · expired (Q9) · P quote failed: lines, totals hidden + retry (I) · O editable, «متابعة» disabled (I) · below minimum · line problems · gate banners (hours missing). n/a: L, R, E1, E2, Q, V, D, K, T, S.
- **CU-17 Checkout:** L quoting, confirm disabled · R re-quote, old numbers dimmed (I) · C · P money retry · O confirm disabled · V inline · Q locked · X same key · K `quote_changed`, `order_blocked` · T guest or 401 → CF-07, form kept (missing) · D-os CU-48, far pin needs location · problems (App. C) · low accuracy «عدّل الدبوس» · address save failed · S → CU-21. n/a: E1, E2; E0 → CU-16.
- **CU-18/19 Sign-in (missing), CU-20:** C reason, country, number · V invalid, landline, length, `not_on_whatsapp` · Q «جارٍ إرسال الرمز…» ≤ 20 s · wait states with countdown · X `unavailable` · XF `app_check_failed` → store · O disabled (I) · C19 60 s countdown, paste · Q19 «جارٍ التحقق…» · V19 `wrong_code` · X19 expired, attempts used · S origin · CU-20 V name, gender, terms; X «تعذّر الحفظ، حاول مجدداً». n/a: R, P, E*, K, T.
- **CU-21/22 Order:** L stage bar skeleton from payload (I) · R pull, socket refetch · C per step (CF-09) · P no captain, no map, no promised time → range · O last stage + «آخر تحديث» · X retry · XF `unknown_order` → CU-37 (I) · K moved state → current · D-os CU-70 · live: placed, accepted, assigned, at restaurant, ready, pickup_pending, picked_up, arrived, door ping, reassignment, item report, edit, time change, +20, +45, emergency, free re-delivery, awaiting collection · finished: delivered (normal, free, reduced), rejected, cancelled (me, auto, ops), failed, rating open/sent/closed, report offer/status, support, reorder. Signed in only. n/a: E*, V, T.
- **CU-23 (missing):** L · C rows → CU-21 · O cached · none left → closes.
- **CU-40:** L reasons · X retry · V note · Q · S · K too late, ended, reasons changed. **CU-41:** by status · P contact unread hides buttons. **CU-42:** C two parts · V stars · Q · S · K rated, closed, not ratable · X. **CU-38:** C 30 s ring · recipient variant · P no phone → no call · K answered elsewhere · Q · X call failed. **CU-24:** L · C · V · D-os → gallery · Q upload, send · S ticket · K reported, closed · X per tile.
- **CU-25, CU-26:** guest CU-72 «سجّل الدخول لترى طلباتك» (+ terms, help on CU-26; missing) · L, load more · C active first · E0 «لا توجد طلبات بعد» + «تصفح المطاعم» · O cached (I) · X retry · CU-26 P contact hidden · X sign-out-everywhere. n/a: E1, E2, Q, V, K, S.
- **Account pages:** CU-27 phone read-only «لتغيير رقمك تواصل مع الدعم» · CU-28 E0 «لا توجد عناوين محفوظة», limit, default, out of zone · CU-29 zone loading/outside/error, K `outside_zones`, `address_limit`, 404 · CU-31 E0 «لا توجد أكواد هنا الآن», «حدّد موقعك لعرض أكوادك», shown code first or unavailable · CU-32 E0 «لا توجد إشعارات», row without target opens its text (I) · CU-33 E0 «لا توجد أسئلة بعد» · CU-34 K `terms_outdated` → reload · CU-35 V `wrong_code`, K `active_order`, S → guest. Each has L, C, X. n/a: P, E1, E2, D, T.
- **CU-36, CU-37, CU-49, bars:** CU-36 version + store, maintenance + return time (both missing), CU-62 → CU-21, lifted → Home · CU-37 + «الرئيسية» · CU-49 open, or «المكتب مغلق الآن، يفتح…», week hours, map (differs), E0 «لم يُحدَّد موقع المكتب بعد…» · CU-62 hidden, one, several, stale offline · CU-61 hidden, count + value, gap · CU-69 app-wide on a failed read (partial).

## Coverage

| Part                                 | ✅  | ⚠   | ❌  |
| ------------------------------------ | --- | --- | --- |
| A. CU sections (33)                  | 13  | 20  | 0   |
| B. Statuses, sub-states, timers (13) | 9   | 4   | 0   |
| C. Error codes (12 groups)           | 8   | 4   | 0   |
| D. Push and realtime (11)            | 5   | 4   | 2   |
| **All (69)**                         | 35  | 32  | 2   |

What closes each ⚠ and ❌:

- §2.1 U3 contact phone → §7.3 edit (D7); U13 → CU-41 line. §2.2 Q14 captain photo → order API.
- §4.1–4.2, §4.7 → CU-36 version and return time, CU-66. §4.5 → app-wide CU-69, skeletons. §6.2 → banner order fix.
- §5.1, §5.2, §19 DoD 1–3 → CU-18, CU-19, CU-52, CU-72 built (D2). §5.5 → CU-49 map.
- §6.1 → CU-60, 61, 62, 23 built; §6.1 wording for one order screen (D5). §7 → CU-06, D3 built.
- §8 → reorder section (D4), faded closed cards, covers. §9 → sticky bar. §10 → «إضافة عنوان», guest code lock, small-change text (D8).
- §11 → `ready` subtitle, captain-changed texts (D7), «تريد تغيير العنوان؟». §14 → #10, #13, #20, #21, #22 (D6, D7).
- §15 and D realtime → no account channel; state read on launch, resume and point change.
- §18 items 2–6 → owner answers (default country, OSM quality, privacy policy, push delivery in Azaz, neighbourhood names). App. B, C → active-order limit action; config-gap wording (D7).
- B: `ready` step, reassignment text (D7); position age and long captain wait settled by D7, built with CU-21.
- C.1 sign-in codes missing from the OpenAPI document; C.2 session end → guest (proposed here); C.4 config-gap wording (D7); C.12 admin-only codes in the customer list → verify.
- D ❌ #17 → CU-22 report status, #20 → template + Home (D6); ⚠ #21 Home, #22 category → CU-07 (D6), outcome-change texts (D7), account realtime.

### Build gaps

1. CU-60, CU-61, CU-23, CU-06 missing; CU-62 home only and stale.
2. Sign-in screens missing; guest confirm silent; `signInFrom` ignores the origin; guests sent home from «طلباتي», «حسابي», CU-15 and banner codes.
3. Point asked every launch; header re-locates instead of CU-06; no «إضافة عنوان» at checkout; code field open to guests.
4. Banner order (account state above emergency stop); CU-66 missing; CU-69 partial.
5. `ready` subtitle, captain-changed texts, «تريد تغيير العنوان؟» missing; CU-49 external map; active-order limit lacks a «طلباتي» action.
6. Push targets #17, #22 category, account rows unmapped; CU-21 and CU-24 lack a sign-in guard.
7. No skeletons, faded closed cards or sticky category bar; CU-44 confirm reads «متابعة».
8. Stale line in `docs/code/apps/customer.md` (the edit banner is built).

## Decisions (owner, 2026-12-02)

- **D1:** WhatsApp codes reach +963 (owner tested). WhatsApp only, as specified, no fallback; C1 measured by country code.
- **D2:** CU-18 and CU-19 wireframed in phase 4, built right after.
- **D3:** The last delivery point is kept between launches; the chip changes it; the zone is re-checked silently.
- **D4:** Reorder is a home section type the admin panel controls (the customer's last orders), not a fixed strip.
- **D5:** One order screen with live and finished modes.
- **D6:** #17 → order report status; #20 gets a template → Home + CU-65; #21 → Home; #22 category → CU-07.
- **D7:** (1) contact phone any country; (2) §11.2's two captain-changed texts in screen and push; (3) `ready` keeps «التحضير» lit with «طلبك جاهز»; (4) item-unavailable push text per §11.6, default channel; (5) CU's three cancelled texts, AP follows; (6) report on a free re-delivery allowed; (7) long captain wait shows nothing new; (8) captain position age after 1 min; (9) drafted wording for location failures, config gaps and outcome-change pushes reviewed in phase 4; (10) «يصل حوالي {الساعة}» after acceptance, measured by T.
- **D8:** F13 minimal `/spec` now («جهّز المبلغ بفئات صغيرة إن أمكن» at checkout and door + the code-for-change rule); F14 after pilot data (C2).
- Navigation model approved: 4 tabs, floating cart, active-order bar, sign-in detour back to the origin, §6.2 interrupt order.

## Follow-ups

- CU §8.1 + AP content home sections: reorder section type (D4).
- CU §6.1: one order screen, two modes (D5).
- CU §14 + server `notifications`: #20 template; #21 lands on Home; #10 text per §11.6; #13 two texts (D6, D7).
- CU §11.1: `ready` step; CU §7.3: contact phone any country; AP cancelled texts follow CU (D7).
- CU §11.3 + order API: captain photo (Q14); captain position age line (D7).
- `/spec` F13: CU §10.5, §11.7 small-change text + code-for-change rule (D8).
- Backlog: the sign-in code delivery-status item stays (captain and restaurant sign-in, C1 measure); the customer gets no fallback (D1).
- Server: sign-in error codes into the OpenAPI document; CU-36 required version and maintenance return time (§4.2, §4.7).
- Phase 4: wording for location failures, config-gap problems, outcome-change pushes (D7).
- Pilot analytics: C1 by country code from day one.

## Sources

Accessed 2026-12-02 unless dated otherwise.

- Specs: CU §1–§19, App. A–C; AP §8.3; [`01-research.md`](01-research.md) hypotheses; [`02-definition.md`](02-definition.md) fail points.
- Navigation: [Apple HIG tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars); [NN/g hamburger menus](https://www.nngroup.com/articles/hamburger-menus/) (2016-06-26); [NN/g mobile navigation](https://www.nngroup.com/articles/mobile-navigation-patterns/) (2015-11-15); [Material navigation bar](https://developer.android.com/develop/ui/compose/components/navigation-bar); [Wolt app update](https://press.wolt.com/en-WW/259625-wolt-app-updated-a-new-way-to-discover-everything-around-you/) (~2026-01); [Swiggy accessibility](https://www.prosus.com/news-insights/2022/designing-the-swiggy-app-to-be-truly-accessible-part-1) (2022-12-13).
- Reorder, checkout, sign-in: [Baymard food delivery benchmark](https://baymard.com/research-articles/food-delivery-and-takeout-ux-benchmark-2026) (2026-08-13); [Baymard food delivery](https://baymard.com/research-articles/food-delivery-takeout-launch) (2022-03-29); [Baymard checkout](https://baymard.com/blog/checkout-flow-ux-optimization) (2026-04-23); [NN/g login walls](https://www.nngroup.com/articles/login-walls/).
- Tracking: Deliveroo design, order tracker (Medium, ~2018); [Uber Eats redesign](https://www.uber.com/us/en/newsroom/eatsredesign/) (2019-04-10).
- RTL: [Dodo Pizza in Arabic](https://dev.to/dodoengineering/how-we-translated-the-dodo-pizza-app-into-arabic-2pki) (2023-05-17).
- States, offline, permissions and push landings: as cited in [`03-flows.md`](03-flows.md).
- The owner's reference concept (Dribbble, 2025–2026): mechanics only.
