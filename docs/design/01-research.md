# Phase 1: Research

Approved by the owner on 2026-12-01. Desk research only (no field access, [`00-framing.md`](00-framing.md)): the pilot launch is the field test. Outputs: the evidence in short, the hypothesis log, five sign-up questions and the pilot's measurement plan. Tags: **V** read at the source, **S** search excerpt only, **I** inference. No published user research covers Syria or a comparable cash-only, post-conflict market, so every Azaz statement below is a hypothesis until the pilot measures it.

## Evidence in short

**Market (north-west Syria).**

- Devices: Syria is 94.8% Android, 5.2% iOS; Samsung, Xiaomi, Infinix and Tecno lead; about 18% run Android 10 or older ([StatCounter, 2026-11](https://gs.statcounter.com/os-market-share/mobile/syrian-arab-republic) V; the version split is I from the same source).
- Internet: 35.8% of Syrians use it ([DataReportal 2026](https://datareportal.com/reports/digital-2026-syria) V). Northern Aleppo runs on Turkish networks and cheaper local 4G lines; a four-day outage in July 2024 (Enab Baladi S).
- Money: transactions are mainly in TRY, with SYP gaining ground and USD kept as a store of value; 62% of vendors report that customers face financial barriers ([REACH JMMI, 2026-05](https://repository.impact-initiatives.org/document/impact/0f035c46/JMMI_WOS_May_2026_V3-1.pdf) V). Idlib prices in USD, is paid in SYP and costs in TRY ([Al-Modon, 2026-06-23](https://www.almodon.com/economy/2026/06/23/اقتصاد-بأربع-عملات-السوريون-يحتسبون-الأسعار-بالآلة-الحاسبة) V). Cash dominates: [Sham Cash had a multi-hour outage in 2026-03](https://srnnews.com/the-media-line-how-digital-payments-are-changing-daily-life-in-idlib-syria/), and no Visa or Mastercard is issued locally (V).
- **Owner, 2026-12-01:** Azaz restaurants price in TRY.
- Competition: no delivery app found in Azaz (Movo is in al-Bab; BeeOrder is in the large cities). The real competitor is ordering by phone, WhatsApp and Facebook (I).
- Literacy: about 20% of Syrians cannot read ([Culture Ministry via Arab News, 2026-09](https://www.arabnews.jp/en/middle-east/syria-steps-up-literacy-drive-as-war-displacement-leave-one-in-five-illiterate-3000096) V; it conflicts with older World Bank figures).

**Customers.**

- Confirmation is the first worry: 55% of Saudis preferred ordering by phone, and 49% feared no confirmation ([YouGov, 2016](https://yougov.com/articles/14827-lack-order-confirmation-biggest-uncertainty-surrou) V).
- Pins fail without landmarks: half of Gojek's trips once started from a wrong pin (S); Grab added landmark photos ([Grab, 2025](https://www.grab.com/inside-grab/stories/upload-a-photo-to-find-the-right-address-on-grab/) V).
- Lateness costs more future orders than earliness wins (about −2.7 against +0.7 a month; Mao et al., 2019 S); past 45 minutes customers are "very unhappy" (Delivery Hero S).
- BeeOrder's top complaints: support and refunds, late or wrong orders, "no driver" rejections after a wait, and app prices above the shop's. Written reviews average 2.7 against 4.8 in the store (BeeOrder research, kept outside the repository).

**Restaurants.**

- Platforms grade merchants on missed orders, online time, accuracy and rating ([Uber Eats Top Eats](https://merchants.ubereats.com/nl/en/technology/reach-customers/top-eats/) V).
- "Ready" taps feed prep-time predictions ([Deliveroo](https://help.deliveroo.com/en/articles/7048177-faqs-order-ready-need-more-time-buttons) V).
- Commission and deductions made without consent drive churn (India 2025, the Yemeksepeti dispute S). Syrian owners told BeeOrder they refuse the percentage (BeeOrder research).
- Jumia Food quit over deep-pocketed rivals and vendor-management cost ([TechCrunch, 2023-12-18](https://techcrunch.com/2023/12/18/jumia-quit-food-delivery-because-of-deep-pocketed-aggressive-rivals-ceo-says/) V).
- **BeeOrder's launch with 5 restaurants failed;** orders moved only with 30% company-funded discounts (founder interview, BeeOrder research S). The narrow opening therefore tests operations and trust, not growth.

**Captains.**

- Pay is shown before accepting because blind acceptance felt unfair ([Uber, 2022](https://www.uber.com/us/en/blog/more-choice-on-trip-requests/) V); formulas couriers cannot check breed distrust (Deliveroo, Shipt S).
- Cash custody: Uber Eats shows "cash you can keep" after each trip ([Uber](https://www.uber.com/ke/en/drive/delivery/cash-delivery/) V). Careem Egypt raised cash limits and added settlement channels because captains went offline to repay ([Zawya, 2022](https://zawya.com/en/press-release/careem-egypt-announces-new-initiatives-for-captains-with-the-beginning-of-2022-ddiz2tt9) V). FOX DROP's model, where the captain pays the restaurant from his own cash, is harsher than both, so his cash caps how many orders he can take (I).
- Safety: 59% of Turkey's motorcycle couriers had an accident, and 68% of the Syrian couriers among them had no social security ([ILO, 2021](https://www.ilo.org/resource/news/helmet-and-two-wheels) V).
- Churn: [20–30% a month in India](https://www.tribuneindia.com/news/business/gig-economy-sees-20-30-monthly-churn-poses-challenge-for-industry-zepto-director/), decided in the first 72 hours (S). BeeOrder captains complain of pay, unpaid waiting and harsh penalties.

**Operations and pilots.**

- Contact reasons: late 50%, wrong order 37%, the courier needing directions 33% ([First Orion via Restaurant Dive](https://www.restaurantdive.com/news/research-shows-delivery-pain-points-from-unidentifiable-calls-to-incorrect/584787/) S). Cancellations average 1.5–3% (Otter S).
- Benchmarks: delivery in 26–38 min; about 2 drops per courier-hour; about 30% of users retained at six months is good ([Lenny, 2020](https://www.lennysnewsletter.com/p/what-is-good-retention-issue-29) V).
- At 100 orders a rate's 95% margin is about ±10 points, so the pilot uses decision bands set in advance, not point targets. Zero events in n orders bounds the rate at 3/n (S).

## What the system measures

The server already records every order state with its time and actor (`order_events`), the timers, offers, contacts between captain, customer and restaurant, alerts with their acknowledgement, tickets, ratings, pickup disputes, cash-desk variances and lost demand. The reports compute success, late rate, accept and prep times, «لم يُضغط جاهز», captain wait, acceptance and on-time rate.

Not measurable today (owner, 2026-12-01: all built before the launch, [`../backlog.md`](../backlog.md)):

- the browse → cart → checkout → placed funnel (no PostHog in any app);
- customer calls and WhatsApp to support (the help sheet does not tell the server);
- the second order within 14 days;
- capacity refusals;
- a sign-in code's delivery;
- app crashes and the device mix (no Sentry in the apps).

## Hypothesis log

Bands (owner, 2026-12-01): set now from the evidence and reset at the two-week review. **Green** means go on, between the bands means fix, **red** means stop widening and fix first.

| #   | Hypothesis                                                    | Risk    | Pilot measure (source)                                                             | Green / red                                     |
| --- | ------------------------------------------------------------- | ------- | ---------------------------------------------------------------------------------- | ----------------------------------------------- |
| T   | Orders succeed and arrive as promised                         | high    | Delivered ÷ placed; on-time rate; p90 placed → delivered (reports)                 | ≥ 95%, ≥ 85%, ≤ 50 min / < 90%, < 70%, > 65 min |
| C1  | A WhatsApp code reaches nearly every customer                 | high    | Code requested → verified, by country code (new)                                   | ≥ 90% / < 80% (add a channel)                   |
| C2  | A pin with a required landmark finds the customer             | high    | Captain calls to the customer per order; arrival → delivered; deliveries off 200 m | Calls ≤ 30%, median ≤ 3 min / calls > 50%       |
| C3  | Customers get their order without calling anyone              | high    | Support contacts per 100 orders, by reason (new)                                   | ≤ 10 / > 20                                     |
| C4  | Full price upfront at shop prices keeps trust                 | medium  | Confirmed price reports; change and cash problem reports per 100                   | 0 / any restaurant with 2 confirmed             |
| C5  | A WhatsApp code and one active order stop fake orders         | medium  | "Customer not answering" outcomes, first order against later ones                  | ≤ 2% / > 5%                                     |
| C6  | Customers prefer the app to phoning the restaurant            | high    | Funnel (new); first orders; second order within 14 days (new)                      | Baseline in two weeks                           |
| C7  | Customers accept the delivery fee despite tight budgets       | high    | Lost demand; basket value; orders a day                                            | Weekly review                                   |
| C8  | The app works on cheap phones and broken networks             | medium  | Crash-free sessions (new); repeated sends                                          | ≥ 99% / < 97%                                   |
| R1  | Staff answer the ring within 3 minutes                        | highest | Accept time p50/p90; auto-cancels at 7 min; auto-pauses                            | p90 ≤ 2 min, 0 auto-cancels / auto-cancels ≥ 1% |
| R2  | Every restaurant has a device that passes the device check    | high    | Device check at activation; minutes open without a receiving device                | All pass / any restaurant > 15 min a day        |
| R3  | Cashiers estimate prep time and press «الطلب جاهز»            | high    | Prep against chosen; «لم يُضغط جاهز»; captain wait                                 | Not pressed ≤ 10%, median wait ≤ 5 min / > 25%  |
| R4  | 60 s of silence at pickup means consent; disputes are rare    | medium  | Confirmed by tap or automatically; disputes per 100                                | ≤ 1 / > 2                                       |
| R5  | Owners accept commission paid later and settle on Saturday    | high    | Settlements on time; statement tickets                                             | ≥ 90% / < 75%                                   |
| R6  | Owners keep item availability current                         | medium  | «نفد الصنف» alerts per 100 orders                                                  | ≤ 2 / > 5                                       |
| K1  | Captains carry enough cash to pay restaurants                 | highest | Offers above the captain's maximum; decline reasons                                | ≤ 5% / > 10%                                    |
| K2  | An unanswered offer means absence, not choice                 | medium  | Expired offers; offline after 3 in a row                                           | ≤ 10% / > 20%                                   |
| K3  | GPS fits the 150 m and 200 m geofences                        | medium  | Arrivals and deliveries outside with a reason                                      | ≤ 5% / > 15%                                    |
| K4  | Captains tell custody from earnings                           | high    | Hand-in variances; statement questions to the office                               | ≤ 1 per 100 orders / > 3                        |
| K5  | Pay keeps captains                                            | high    | Captains active week on week; online hours                                         | Loss ≤ 10% in two weeks / > 20%                 |
| O1  | One dispatcher handles manual dispatch in the first two weeks | medium  | Critical alert → acknowledged; alerts an hour                                      | ≤ 1 min / > 3 min                               |
| O2  | A daily exchange rate is enough                               | medium  | Stale-rate alerts; variances tied to the rate                                      | Weekly review                                   |

## Five sign-up questions

FOX DROP's partner team asks each restaurant owner these at sign-up and records the answers with the restaurant.

1. How do delivery orders reach you today, who delivers them, and about how many a day? (C6, R1)
2. Which currency do you price in, and which currency do most customers pay in? (C4, O2)
3. Who will take orders at the rush hour, on which device, and does it stay on when the power is cut? (R1, R2)
4. How many minutes does your best-selling dish take at the rush hour? (R3)
5. What annoys you most about delivery orders today? (anything we did not expect)

## Pilot measurement plan

No research calls (owner, 2026-12-01). The users' voice comes from the data, tickets, rating reasons, problem reports and the sign-up answers.

| What                                                                   | From                                       | Who reads it                   | How often                       |
| ---------------------------------------------------------------------- | ------------------------------------------ | ------------------------------ | ------------------------------- |
| Trust floor: missed orders, cash variances, success, on time, alerts   | Server reports and the dashboard (AP §9.1) | The dispatcher on duty         | Every shift                     |
| The hypothesis log against its bands                                   | Reports, PostHog, Sentry, tickets, ratings | The owner, with Claude's brief | Weekly                          |
| Two-week review: baselines, targets, bands reset, the next restaurants | All of the above and the sign-up answers   | The owner                      | After two weeks, then each step |
| Growth: funnel, first orders, second order within 14 days, lost demand | PostHog and reports                        | The owner                      | Weekly, judged after widening   |
