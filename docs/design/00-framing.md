# Phase 0: Framing

Approved by the owner on 2026-12-01. It frames the design work of the five surfaces: goals, constraints, success measures and principles. It sets no visual direction (phase 5).

## Context

- V1 is built through every layer with unstyled screens, logic kept apart from presentation; the launch waits for the styled screens (roadmap, L.11). Design dresses flows that the specs define and the code runs. A finding that contradicts a spec becomes a spec change the owner decides (`/spec`), never a silent design change.
- Launch scale (owner): medium, about 20 to 40 restaurants, 20 to 30 captains and 100 to 300 orders a day in Azaz, opened narrow (about 5 restaurants for the first two weeks) and widened after each review.
- No field access and no designer for now (owner): phase 1 is desk research, and the pilot launch is the field test; Claude leads phases 1 to 4, and a freelance designer with right-to-left experience reviews phases 5 and 8.

## Goal

Every party completes its part of an order at the first attempt, on a cheap phone, a broken network and in the sun, with no surprise about money.

**Priority (owner):** trust and growth. Trust is the floor growth stands on: no missed order, correct cash and kept promises are limits never traded; growth is measured on top of them by first orders and second orders.

| Party        | Goal                                                                                                                           |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------ |
| Customer     | Orders at a full price known in their own currency, always knows who acts next, and receives the order without calling anyone. |
| Restaurant   | Never misses an order, accepts in one tap, hands over on time so no captain waits; owners read their account clearly.          |
| Captain      | Sees the money before accepting, finishes each step with one button and one hand, never mixes custody with earnings.           |
| Operations   | Understands the platform within 10 seconds (AP §9.1), fixes any order from its detail and previews every money effect.         |
| Owner portal | Reviews sales, statements and settlements and exports them without calling anyone.                                             |

## Constraints

**Hard:** Android 8.0 and iOS 15.5, low-cost Android phones first; intermittent internet over Turkish networks and rationed electricity; direct sunlight, riding with gloves, noisy kitchens; Arabic right to left with Western digits; cash only, in several currencies (TRY, SYP after its 2026 redenomination, USD); addresses as a pin and a landmark; the size and data budgets (customer app under 25 MB, captain under 2 MB per order); the built flows and the specs' hard rules (targets of 48 dp, the captain's 64 dp step button, usable at 130% text); the brand pack (`docs/brand/`); no field research and no designer before phase 5.

**Soft:** the spec-author rules (S, K, Q), which the owner may change when evidence says so.

## Success measures

Baselines come from the pilot's data (architecture §16, AP §9.1.2, RA §11, CA §11); targets are set after the first two weeks. Phase 1 sets decision bands from the evidence, reset at the two-week review (owner, 2026-12-01; [`01-research.md`](01-research.md)).

| Level       | Measures                                                                                                                                                                      |
| ----------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Trust floor | Missed orders (rings unanswered, auto-cancelled at 7 min); cash variances at hand-in and pickup disputes; on-time rate against the promise; success rate (delivered ÷ placed) |
| Growth      | Browse → cart → checkout → placed funnel; first orders; second order within 14 days; lost demand (zone votes, capacity refusals)                                              |
| Customer    | Calls to support or the restaurant during an order; problem reports per 100 orders                                                                                            |
| Restaurant  | Time to accept; «لم يُضغط جاهز»; captain wait at the restaurant                                                                                                               |
| Captain     | Time to accept an offer; expired offers; arrival and delivery outside the geofence; statement questions to the office                                                         |
| Operations  | Alert to action time; corrected money adjustments                                                                                                                             |
| Design      | WCAG 2.2 AA, with the owner's orange exception (below); every screen usable at 200% text; Flutter guideline tests for target size, labels and contrast                        |

**Orange exception (owner, 2026-12-05):** the brand orange `#FF6E31` stays as it is where the identity shows: white text on it (2.79:1, the promo card, the customer's main buttons, the selected tab, the captain's slide and sheet header, the restaurant's new-order header and takeover) and orange text on ivory (2.68:1) or on a white card (2.79:1, the home frames' «اطلب الآن»). Its text is at least 15 Bold, and the state it shows is never in the colour alone. Everything else meets AA. See [`05-visual-direction.md`](05-visual-direction.md).

## Principles

1. **Nothing is missed.** Sound together with a lasting visual state; never colour alone or sound alone.
2. **Money is clear before every decision,** in the payer's currency.
3. **One main action per screen.**
4. **Readable at a glance, in the sun, with one hand.**
5. **Honest about the network.** Works from what is cached, shows what is still sending, never does an action twice.
6. **The words people in Azaz use.** Text with an icon, never an icon alone; labels taken from users' own words. One exception (owner, 2026-12-05): the customer app's four bottom tabs are icons only, each with its accessibility label.
7. **Research and wireframes before looks.** No colour before phase 5.
8. **Every assumption is a hypothesis with a measure,** logged in phase 1 and checked in the pilot.

## Sources

- Specs: CU §1.4, RA §1.4, CA §1.4 and §6.2, AP §1.3 and §9.1, architecture §13 and §16; the BeeOrder research kept outside the repository.
- Azaz market: [lira adoption, 2020](https://english.enabbaladi.net/archives/2020/07/residents-of-northwestern-syria-replace-syrian-pound-with-turkish-lira/), [new Syrian pound](https://www.thenationalnews.com/business/economy/2025/08/22/syria-to-revalue-pound-and-print-new-banknotes-to-boost-economic-recovery), [network outage, 2024](https://english.enabbaladi.net/archives/2024/07/for-the-fourth-day-internet-networks-are-down-or-weak-in-northern-syria/).
- Benchmarks: [Uber Lite](https://www.uber.com/blog/engineering-uber-lite/), [Grab app size](https://engineering.grab.com/project-bonsai), [Grab photo addresses](https://www.grab.com/inside-grab/stories/upload-a-photo-to-find-the-right-address-on-grab/), [Deliveroo prep time](https://go.deliveroo.com/improved-prep-time), [DoorDash merchant quality](https://help.doordash.com/en-us/merchants/article/what-is-service-quality-reporting), [Swiggy partner app](https://blog.swiggy.com/?p=7950), [Uber driver app](https://www.uber.com/newsroom/new-driver-app), [Uber Eats cash](https://www.uber.com/us/en/blog/introducing-cash-payment-for-deliveries/), [Careem Captain](https://www.netguru.com/featured/careem-captain-product-design), [Toters Cash](https://totersapp.com/toters-cash-lebanon-draft).
- Practice: [GOV.UK discovery](https://www.gov.uk/service-manual/agile-delivery/how-the-discovery-phase-works), [outcomes over outputs](https://www.producttalk.org/2021/05/outcomes-vs-outputs/), [HEART for work tools](https://www.nngroup.com/articles/castle-framework/), [Build for Billions](https://developer.android.com/docs/quality-guidelines/build-for-billions), [offline-first](https://developer.android.com/topic/architecture/data-layer/offline-first), [WCAG 2.2](https://www.w3.org/TR/WCAG22/), [bidi basics](https://www.w3.org/International/articles/inline-bidi-markup/uba-basics), [Arabic plurals](https://www.unicode.org/cldr/charts/latest/supplemental/language_plural_rules.html).
