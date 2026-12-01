# Phase 2: Definition

Approved by the owner on 2026-12-02. Short proto-personas, one journey per party and the service blueprint of one cash order across every party. Built on [`00-framing.md`](00-framing.md) and [`01-research.md`](01-research.md), the V1 specs and `docs/domain/`. No colours, layouts or screens (phase 5).

## Method

- **Proto-personas, not research personas.** No field research is possible, so each persona is a hypothesis built from desk evidence and revised from the pilot's data ([NN/g, 2020-06-21](https://www.nngroup.com/articles/persona-types/)). Goals and behaviour lead; demographics only where evidence says they change behaviour ([NN/g, 2017-08-06](https://www.nngroup.com/articles/personas-jobs-be-done/); Indi Young). Context traits follow the next-billion-users dimensions: device, cost, connectivity, power, cash, trust, who helps ([Sambasivan et al., ACM interactions, 2017](https://dl.acm.org/doi/10.1145/3085558); [Medhi et al., TOCHI, 2011](https://dl.acm.org/doi/10.1145/1959022.1959024)).
- **Trait tags.** **F** fact with its source; **I** inference from facts; **H-xx** an assumption tied to a hypothesis in the phase 1 log, measured in the pilot. Source tags V, S and I as in phase 1.
- **Journeys** are future-state maps, one party each, with assumptions labelled ([NN/g Journey Mapping 101, 2026](https://www.nngroup.com/articles/journey-mapping-101/); [NN/g hybrid maps, 2020](https://www.nngroup.com/articles/hybrid-journey-mapping/)).
- **Blueprint** lanes follow [Bitner, Ostrom and Morgan (California Management Review, 2008)](https://journals.sagepub.com/doi/10.2307/41166446), with fail and wait points and their times after Shostack (HBR, 1984). The customer holds the top lane; the restaurant and the captain are frontstage actors, each beside their app (I: no published method covers multi-sided platforms).

## Evidence added in this phase

- Wages are small against a meal: 50–80 TRY a day for labourers in Azaz (Enab Baladi, 2023-11-10, V); 91% of north-west families are below the poverty line ([Syria TV, 2024-11-12](https://www.syria.tv/), V). Early customers are a thin slice: salaried staff, students, returnees and families with remittances (I).
- Delivery already exists in Azaz informally, through Facebook, WhatsApp and motorbikes (Enab Baladi, 2024-01-23 and 2024-11-12, V); an app called «بين يديك» reached Azaz before ([Focus Aleppo, 2021-01-13](https://focusaleppo.org/), V).
- Food quality is the first trust worry: food-poisoning complaints in Azaz, answered with a free meal (Enab Baladi, 2024-11-12, V).
- Azaz businesses think in USD (98%), 8% employ a woman, 23% also run generators ([REACH, 2023-01](https://repository.impact-initiatives.org/), V); many restaurants were opened by displaced owners (Enab Baladi, 2021-10-01, V).
- Couriers in Syria are students, graduates and breadwinners on USD 300–600 Chinese motorbikes; fuel and repairs take about a third of earnings; they pay for fake orders themselves; most orders come between noon and 22:00 (Enab Baladi, 2023-06-04, 2026-07-19, V). Latakia bans motorbikes at night from 2026-12-01 (Enab Baladi, 2026-12-01, V): a regulatory risk to watch in Azaz.
- Small change is missing in both currencies: no 5-pound new SYP note, few small TRY coins; people waive the change or round (Enab Baladi, 2026-08-03, V).
- Platforms measure the restaurant hand-off most: Grab cut driver wait from 6.4 to 5.6 min with just-in-time dispatch and a "ready" prompt ([Grab, 2023-03-08](https://www.grab.com/sg/inside-grab/stories/cutting-down-wait-times-delivery-drivers/), V); accept, ready and need-more-time are the shared restaurant signals ([Deliveroo, 2026-03-11](https://help.deliveroo.com/en/articles/7048177), V).
- A moderate ETA range satisfies more than a point estimate ([Chicago Booth Review, 2025-01-21](https://www.chicagobooth.edu/review/late-deliveries-annoy-customers-dont-have-to), V). Swiggy shows "cash in hand" on the courier's home ([Swiggy, 2019-04-08](https://blog.swiggy.com/?p=7950), V); Careem redesigned a receipt most captains misread ([Netguru](https://www.netguru.com/clients/careem-captain-product-design), V).
- Gaps, none found: Azaz population, women's phone ownership, whether restaurants keep a delivery boy today, Azaz motorbike rules, how a woman receives a male courier at the door.

## Personas

Owner, 2026-12-02: the second customer persona is a mother ordering for the family; launch captains are young full-time riders; one dispatcher per shift also runs the cash desk (D1).

**Samer, a young salaried customer (early adopter).** Paid in USD or TRY (I); a mid-range Android on a Turkish line, lives on WhatsApp (F: StatCounter 2026, Sussex 2021); may have used delivery apps in Turkey (I, gap). Orders today by phone or WhatsApp (H-C6). Wants the full shop price in his currency upfront and to know who acts next without calling (framing). Fears no confirmation (F: YouGov 2016), bad food (F: Enab Baladi 2024) and app prices above the shop's (F: BeeOrder research). Needs: the code arrives (H-C1), a pin with a landmark finds him (H-C2), the delivery fee is acceptable (H-C7).

**Umm Ahmad, ordering for her family.** A household of about five (F: GOAL 2026); orders for dinner or a gathering, maybe on a shared phone (CU Q3) or for another recipient (CU U5). Wants the total early to ready the cash and the change (I). Fears change shortage (F: Enab Baladi 2026) and who opens the door (H, gap). Needs: full price upfront keeps trust (H-C4).

**Abu Khaled, restaurant owner.** Runs a shawarma and broasted shop, likely opened after displacement (F: Enab Baladi 2021); prices in TRY (F: owner), thinks in USD (F: REACH 98%); takes delivery orders by phone today (I, sign-up question 1). Wants no missed order, a clear account and a Saturday with no surprises. Fears deductions without consent (F: BeeOrder research). Needs: accepts commission paid later (H-R5), keeps availability current (H-R6).

**Mohammad, cashier at the rush hour.** Noisy counter, busy hands, answers the shop phone too (I, RA §1.4); a shared device that may die with the power (F: REACH, 23% on generators). Wants one-tap accept and not to be blamed for others' mistakes. Needs: answers within 3 minutes (H-R1, highest risk), presses «الطلب جاهز» (H-R3), has a device that passes the check (H-R2).

**Omar, 22, full-time captain on a Chinese motorbike.** A student or breadwinner (F: Enab Baladi 2026); Xiaomi or Infinix (F: StatCounter); works noon to night (F); fuel and repairs eat a third of his income (F). Wants to see the pay before accepting (F: Uber 2022), Thursday pay and fair rules. Fears running out of cash to pay restaurants (H-K1, highest risk), fake orders (F), mixing custody with earnings (H-K4) and accidents (F: ILO 2021, Enab Baladi 2025). Needs: an unanswered offer means absence (H-K2), GPS fits the geofences (H-K3), pay keeps him (H-K5).

**Hassan, dispatcher and cash desk on one shift.** Holds OPS and FIN (D1), dispatches by hand (D6), on a laptop and a phone, reaching everyone by phone and WhatsApp (AP §9.9.3). Wants to read the platform in 10 seconds, fix any order from its detail and preview every money effect (AP §9.1). Under pressure from repeated critical alerts, the daily cash count and customer calls. Needs: one person is enough in the first two weeks (H-O1).

## Journeys

**Customer (Samer).**

| Stage            | Action                                             | Thought, feeling            | Pain                                | Opportunity                            |
| ---------------- | -------------------------------------------------- | --------------------------- | ----------------------------------- | -------------------------------------- |
| Location         | Installs, drops the pin                            | "Do they reach us?"         | Zone not served                     | «قريباً في منطقتك» with a vote         |
| Browse and cart  | Picks items, sees the minimum                      | "Is this the shop's price?" | Price doubt                         | The parity badge                       |
| Checkout, signup | Sees the TRY total with equivalents, WhatsApp code | "What exactly will I pay?"  | Code does not arrive (C1)           | The total on the confirm button        |
| Waiting          | Follows restaurant → preparing → on the way        | Anxious until accepted      | The first minutes before acceptance | Arrival time as soon as it is accepted |
| Door             | «عند الباب», readies the cash                      | "Do I have change?"         | Change, being found (C2)            | «جهّز {المبلغ}» in every currency      |
| After            | Rates or reports                                   | Pleased or angry            | No cash refund                      | A fast code, «اطلب مرة أخرى»           |

Umm Ahmad's journey is the same, with a larger basket, a recipient at the door and change as the main worry.

**Cashier (Mohammad).**

| Stage     | Action                                    | Feeling                 | Pain                     | Opportunity                              |
| --------- | ----------------------------------------- | ----------------------- | ------------------------ | ---------------------------------------- |
| Opening   | Checks the device receives                | Afraid to miss an order | Power and device (R2)    | Device check, a lasting status           |
| Ring      | Reads the order, accepts with a prep time | Rushed at the counter   | Ring during another task | One-tap accept with the time preselected |
| Preparing | Cooks, presses «الطلب جاهز»               | Forgets                 | «لم يُضغط جاهز» (R3)     | A reminder when the time runs out        |
| Pickup    | Takes the cash, confirms within 60 s      | "Is the amount right?"  | Amount disputes (R4)     | The amount per currency line             |

**Owner (Abu Khaled):** activation → menu built by the team → reports → Saturday statement → partial payment and receipt. Pain: deductions he cannot explain. Opportunity: every deduction arrives with its reason and amount.

**Captain (Omar).**

| Stage         | Action                                   | Feeling                          | Pain                           | Opportunity                            |
| ------------- | ---------------------------------------- | -------------------------------- | ------------------------------ | -------------------------------------- |
| Going online  | Switches on, sets the most he carries    | "How much cash do I have?"       | Blocked for yesterday's cash   | The reason and the next step           |
| Offer (45 s)  | Sees pay, pay-the-restaurant and collect | A quick decision                 | Missing the ring in his pocket | Looping ring over the lock screen      |
| At restaurant | Waits, checks items, pays                | Frustrated when the wait grows   | Waiting, amount disputes       | Waiting pay shown                      |
| At the door   | Calls, pings, hands over, gives change   | Tense when no one answers        | Fake orders, change            | The door pings and the operations path |
| End of day    | Hands cash in at the office              | "Is this mine or the company's?" | Mixing them (K4)               | Custody kept apart from earnings       |
| Thursday      | Collects his pay                         | Satisfied or doubtful            | Deductions                     | A statement per order                  |

**Operations (Hassan):** shift start → alerts (3 min, 5 min, 15 min, +20) → manual assignment → calls → setting outcomes → cash desk → daily report. Pain: critical alerts piling on one person. Opportunity: alerts ranked by risk, each with its next action.

## Service blueprint: one cash order

Example from AP §8.4 in TRY: items 400, fee 40, code −30. The customer pays the captain 410 at the door; the captain pays the restaurant 400 from his own cash and hands in +10 the same day; his pay of 35 comes on Thursday; the restaurant's commission of 60 on Saturday.

| Lane                             | 1 Order                                   | 2 Awaiting accept                                  | 3 Preparing and assignment                            | 4 At the restaurant                       | 5 Pickup and payment                          | 6 On the way                     | 7 Door and cash                                      | 8 After                                | 9 Settlements                      |
| -------------------------------- | ----------------------------------------- | -------------------------------------------------- | ----------------------------------------------------- | ----------------------------------------- | --------------------------------------------- | -------------------------------- | ---------------------------------------------------- | -------------------------------------- | ---------------------------------- |
| Evidence                         | Total on «تأكيد الطلب» with equivalents   | «بانتظار تأكيد المطعم», range                      | «يصل حوالي…», captain card                            | «الكابتن وصل إلى المطعم», «جاهز»          | Payment lines, 60 s countdown                 | Live map, call button            | «جهّز 410 ₺», cash and change                        | «استلم الكابتن / أعاد لك»              | Numbered receipts, statements      |
| Customer                         | Picks, signs in by code, confirms         | Waits, may cancel                                  | Follows                                               | Follows                                   | (not visible)                                 | Follows, may call                | Pays in any currency, takes change                   | Rates (3 d), reports (24 h), reorders  | Dues at the office only if blocked |
| **Line of interaction**          |                                           |                                                    |                                                       |                                           |                                               |                                  |                                                      |                                        |                                    |
| Restaurant                       | —                                         | Ring on every device, accept with a time or reject | Cooks, sees the captain coming                        | Chime on arrival, «الطلب جاهز»            | Counts, confirms or «المبلغ غير صحيح»         | «مع الكابتن»                     | —                                                    | History, ratings in aggregate          | Owner pays commission on Saturday  |
| Captain                          | —                                         | —                                                  | Sees pay, pay 400, collect 410; accepts               | Arrives within 150 m, waits, checks items | Pays 400, «دفعت للمطعم واستلمت الطلب»         | Rides with pin and landmark      | Arrives within 200 m, pings, records cash and change | Summary: pay, custody, due today       | Hands in daily, paid Thursday      |
| Frontstage tech                  | Server quote, capacity check, code        | Looping full-screen ring, first device wins        | 45 s offer, one at a time                             | Geofence, wait timer                      | Pickup ring; status and custody in one action | Position every 10 s              | Change at the order's rates                          | Report window, outcome pushes          | Receipt in the app at once         |
| **Line of visibility**           |                                           |                                                    |                                                       |                                           |                                               |                                  |                                                      |                                        |                                    |
| Operations                       | —                                         | Critical alert at 3 min                            | Manual assignment (D6)                                | Warning at 10 min wait                    | Critical alert on dispute                     | Late and GPS alerts              | «زبون لا يرد»: wait or fake; shortfalls              | Tickets within 24 h                    | Cash desk count per currency       |
| **Line of internal interaction** |                                           |                                                    |                                                       |                                           |                                               |                                  |                                                      |                                        |                                    |
| Support processes                | Zones, OSRM, rate and commission snapshot | Order timers, outbox                               | Dispatch: online, under cash limit, 3 km, max carried | Location every 10 s                       | Ledger: `custody.pay_merchant`                | Real-time channels, OSRM         | Ledger: collect, change; outcome                     | Ledger: commission, order pay; reports | Ledger, rates, daily report        |
| Timers                           | —                                         | 3 min alert, 7 min auto-cancel                     | 45 s offer, 5 min no captain, +10 prep                | 10 min wait, 15 min ready without captain | 60 s auto-confirm, 10 min dispute             | +20 apology, +45 code, 2 min GPS | 3 pings × 5 min                                      | 24 h report, 3 d rating, 7 d outcome   | 06:00 cutoff, +4 h, Thu, Sat       |
| Fail points                      | F1, F2                                    | F3, F4                                             | F5, F6, F7                                            | F6, F8                                    | F9                                            | F10, F11                         | F12, F13, F14                                        | F15                                    | F16, F17                           |

**Fail points.**

| #   | What happens                                                  | Timer                        | Who acts                                                         | What others see                               | Hyp.       |
| --- | ------------------------------------------------------------- | ---------------------------- | ---------------------------------------------------------------- | --------------------------------------------- | ---------- |
| F1  | The WhatsApp code does not arrive                             | resend 60 s, valid 5 min     | Customer waits; no emergency path for customers                  | —                                             | C1         |
| F2  | No captain in range: «الضغط عالٍ الآن», lost demand           | —                            | System                                                           | Owner, in reports                             | C7, K1     |
| F3  | Restaurant does not answer; 3 a day pause it until ops resume | 3 min, 7 min                 | Ops call or accept on its behalf                                 | Customer: apology and similar restaurants     | R1, R2     |
| F4  | Restaurant rejects (item, closed, busy)                       | —                            | Restaurant                                                       | Customer: reason, order without the items     | R6         |
| F5  | No captain after search start, or ready without a captain     | 5 min, 15 min                | Ops assign, or call the customer: wait or cancel with a code     | Restaurant: «بانتظار كابتن»                   | K1, K2, O1 |
| F6  | Preparation late, or ready never pressed                      | +0, +10                      | Ops change the time                                              | Customer: new arrival time                    | R3         |
| F7  | Item ran out after acceptance; pickup blocked                 | 3 min to acknowledge an edit | Ops call the customer, then edit or cancel                       | Customer: new total; captain: new amounts     | R6         |
| F8  | Captain waits at the restaurant                               | 10 min                       | Ops; waiting pay starts                                          | Restaurant: «ينتظر منذ…»                      | R3         |
| F9  | Pickup amount disputed, before or within 10 min after         | 60 s, 10 min                 | Captain pays the difference, or ops and finance correct          | Captain: the restaurant's amount              | R4         |
| F10 | Captain cannot finish, emergency, or GPS lost                 | 2 min                        | Ops reassign or hand over to another captain                     | Customer: «تغيّر الكابتن»                     | K3, K5     |
| F11 | Delivery late                                                 | +20, +45                     | System and ops                                                   | Customer: apology, then a code                | T          |
| F12 | Customer does not answer at the door                          | 3 pings × 5 min              | Ops: wait, or fake with dues and a block                         | Captain: what to do with the food             | C5         |
| F13 | Collection shortfall or not enough small change               | —                            | Ops decide who bears it                                          | Customer: dues, or a code for the change      | C4, K4     |
| F14 | Pin far or address wrong, delivery beyond 200 m               | —                            | Captain calls and gives a reason; **no field flow in the specs** | Ops: info alert                               | C2, K3     |
| F15 | Missing, wrong or damaged items, or wrong change              | 24 h report, 24 h reply      | Support: a code or a free re-delivery                            | Restaurant or captain: charged if responsible | C3         |
| F16 | Cash count differs at the office desk                         | 06:00 cutoff                 | Finance records it; **no path in the captain app**               | Captain: open custody blocks going online     | K4         |
| F17 | Restaurant does not pay the Saturday statement                | +2 days                      | Finance and the owner; no automatic pause                        | Owner: banner and push                        | R5         |

## Findings for later decisions

Each goes to `/spec` when the owner takes it up, never into a silent design change:

- The captain app has no path for a cash-count difference at the desk (F16), and there is no field flow for a wrong address (F14).
- Customers cannot sign in while WhatsApp sending is down (F1; architecture §8.3.5).
- Missing small change may break the door step (F13); the specs give a code for a change shortfall, but not what the captain does with no change at all.
- A night ban on motorbikes, as in Latakia, would cut the peak hours; watch Azaz's council.

## Sources

- Specs: CU, RA, CA and AP (V1), `docs/domain/01`–`11`, architecture §4, §6, §7, §8, §12–§14.
- Method: [NN/g persona types](https://www.nngroup.com/articles/persona-types/), [personas and JTBD](https://www.nngroup.com/articles/personas-jobs-be-done/), [journey mapping](https://www.nngroup.com/articles/journey-mapping-101/), [hybrid maps](https://www.nngroup.com/articles/hybrid-journey-mapping/), [blueprints](https://www.nngroup.com/articles/service-blueprints-definition/), [Bitner et al. 2008](https://journals.sagepub.com/doi/10.2307/41166446), Shostack (HBR, 1984), [GOV.UK user needs](https://www.gov.uk/service-manual/user-research/start-by-learning-user-needs), [Sambasivan et al. 2017](https://dl.acm.org/doi/10.1145/3085558), [Medhi et al. 2011](https://dl.acm.org/doi/10.1145/1959022.1959024).
- Platforms: [Grab wait times](https://www.grab.com/sg/inside-grab/stories/cutting-down-wait-times-delivery-drivers/), [Deliveroo buttons](https://help.deliveroo.com/en/articles/7048177), [Deliveroo prep time](https://go.deliveroo.com/improved-prep-time), [Swiggy partner app](https://blog.swiggy.com/?p=7950), [Careem Captain](https://www.netguru.com/clients/careem-captain-product-design), [Uber Eats redesign](https://www.uber.com/us/en/newsroom/eatsredesign/), [Instacart shopper help](https://company.instacart.com/), [Chicago Booth on ETAs](https://www.chicagobooth.edu/review/late-deliveries-annoy-customers-dont-have-to), [Toters Cash](https://totersapp.com/toters-cash-lebanon-draft).
- People: Enab Baladi (2021-10-01, 2023-06-04, 2023-11-10, 2024-01-23, 2024-11-12, 2025-11-30, 2026-07-19, 2026-08-03, 2026-12-01), [Focus Aleppo, 2021](https://focusaleppo.org/), [REACH Azaz businesses, 2023-01](https://repository.impact-initiatives.org/), GOAL needs survey (2026-04), [Syria TV, 2024-11-12](https://www.syria.tv/), ARIJ on Baghdad couriers (2025-09-14).
