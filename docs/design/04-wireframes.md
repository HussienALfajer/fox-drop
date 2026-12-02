# Phase 4: Grey wireframes

Part (a), sign-in and the customer app, approved by the owner on 2026-12-02. Parts (b) restaurant app and owner portal, (c) captain app and (d) admin panel follow, each evaluated and approved before the next. Grey screens fix what each screen holds, in what order, in every state; looks (colour, font, icons, shape, motion) come in phases 5 and 8.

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
- **Bottom bar:** floating or full width is decided in phase 5; the four labelled tabs stay.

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
- At 360 × 640 the cart button, the active-order bar and the tab bar take about 30 % of the screen: phase 5 makes them compact together.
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

## Sources

Accessed 2026-12-02.

- Fidelity, prototypes and content: [NN/g hi-lo fidelity](https://www.nngroup.com/articles/ux-prototype-hi-lo-fidelity/); [NN/g wireflows](https://www.nngroup.com/articles/wireflows/); [NN/g fake copy](https://www.nngroup.com/videos/fake-copy/); [NN/g empty states](https://www.nngroup.com/articles/empty-state-interface-design/); [NN/g skeleton screens](https://www.nngroup.com/articles/skeleton-screens/); [Android offline-first](https://developer.android.com/topic/architecture/data-layer/offline-first).
- Screen size and touch: [StatCounter, Syria screen resolutions](https://gs.statcounter.com/screen-resolution-stats/mobile/syrian-arab-republic); [StatCounter, Syria mobile OS](https://gs.statcounter.com/os-market-share/mobile/syrian-arab-republic); [Android window size classes](https://developer.android.com/develop/ui/compose/layouts/adaptive/use-window-size-classes); [NN/g touch targets](https://www.nngroup.com/articles/touch-target-size/).
- Right to left and tools: [Material bidirectionality](https://m2.material.io/go/design-bidirectionality); [Android auto-mirrored icons](https://developer.android.com/reference/kotlin/androidx/compose/material/icons/Icons.AutoMirrored); [Figma right-to-left text](https://help.figma.com/hc/en-us/articles/4972283635863); [Figma prototypes on mobile](https://help.figma.com/hc/en-us/articles/360040321093).
- Evaluation and testing: [NN/g ten heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/); [NN/g severity ratings](https://www.nngroup.com/articles/how-to-rate-the-severity-of-usability-problems/); [NN/g heuristic evaluation](https://www.nngroup.com/articles/how-to-conduct-a-heuristic-evaluation/); [NN/g cognitive walkthroughs](https://www.nngroup.com/articles/cognitive-walkthroughs/); [NN/g lower-literacy users](https://www.nngroup.com/articles/writing-for-lower-literacy-users/); [NN/g five users](https://www.nngroup.com/articles/5-test-users-qual-quant/); [NN/g moderated remote tests](https://www.nngroup.com/articles/moderated-remote-usability-test/).
- Delivery apps: [Baymard food delivery](https://baymard.com/blog/food-delivery-takeout-launch); [Zomato on Android](https://developer.android.com/stories/apps/zomato?hl=en).
- The owner's reference concept (Dribbble, 2025–2026): structure only, kept outside the repository.
