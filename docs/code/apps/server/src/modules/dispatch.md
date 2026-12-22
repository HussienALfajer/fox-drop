# dispatch module

> Moved here from `apps/server/src/modules/dispatch/CLAUDE.md` on 2026-11-20. In these notes, a folder's `CLAUDE.md` (or "its `CLAUDE.md`") means that folder's file under `docs/code/` when there is one, otherwise the folder's own `CLAUDE.md`; the folder's own `CLAUDE.md` now holds only the rules for working there.

Eligibility, ranking, offers, assignments and handovers (architecture §4.2): manual dispatch (D6, the launch mode: operations' offers and direct assignments), the automatic dispatcher of «آلي» and «مختلط» (slice 2.15b), the captain's answer and the offer timer (AP §9.3.2, §9.12.6, §8.3; CA §8, §15; owner decisions 2026-11-06 and 2026-11-11).

## Rules

- **What this module owns:** the offers (`dispatch.offers`), the orders that left automatic dispatch (`dispatch.manual_orders`) and the keys of its commands (`dispatch.idempotency_keys`).
  The order, its captain and its captain track (AP §8.2) are `ordering`'s: every change goes through `OrderAssignments` from `ordering/index.ts` (`find`, `lock`, `assignable`, `change`), which writes the order, its event and its outbox row in this module's transaction.
  Captains' state, eligibility and pay come from `CaptainsService`;
  the restaurant from `MerchantsService`;
  distances from `GeoService`.
- **Locks:** a command locks the order first (`OrderAssignments.lock`), then the offer (`FOR UPDATE`), then the captain (`CaptainsService.assignmentLock`, which reads the city's rules before the transaction and returns the function that locks the row in it).
  Going offline locks the captain too and is refused with an active order, so an assignment and going offline never cross.
  Slow reads (the candidates, the road distance, the settings) run before the transaction;
  pg-boss connects (`jobs.ready()`) before any lock.
- **Assign (AP §9.3.2 «تعيين كابتن»):** `POST /v1/admin/orders/{orderId}/assign` (`{ captainId }`, `operations.manage`: OWN and OPS, with `Idempotency-Key`).
  The order must be `accepted` or `ready` with no captain and no open offer (`409 order_not_assignable`; an order still `placed` waits for the restaurant, CA §8.1).
  The captain must be eligible now (`CaptainsService.candidates`): `409 captain_not_eligible` with its reasons (`busy`, `cash_limit`, `closed_due`, `simulated_location`, `out_of_range`, `vehicle_not_allowed`, or `offline` when not listed), checked again under the captain's lock, and with no other open offer (`409 captain_has_offer`, CA §8.1, also a unique partial index).
  With `dispatch.manual_assign_requires_accept` (true) the captain gets an offer (`order.offered`);
  without it the order is the captain's at once (`order.assigned`, actor the admin).
  Audited as `order.assign_captain`.
  The answer is the order's dispatch state: its status, version, captain track, captain and open offer.
- **The assignment picker (AP §9.3.2):** `GET /v1/admin/orders/{orderId}/captains` (`operations.manage`) lists every online captain of the city nearest the restaurant first (`CaptainsService.candidates`), eligible or greyed out with its reasons, each with the distance and ETA to the restaurant (by road for its vehicle at `order.eta_speed_kmh` within the search radius, the straight line and no ETA beyond it), its orders assigned since the business day began (`finance.business_day_cutoff`), its cash-limit usage and its acceptance rate over its last `captain.acceptance_window_offers` answered offers (CA §11.1, null without one).
- **The offer (CA §8.2):** kept with what it showed when it opened: the road distance from the captain's live position to the restaurant for its vehicle (`GeoService.distance`, owner decision 2026-11-06) and the order pay of the pay table the order kept for the trip (`CaptainsService.orderPay`, before any waiting).
  `GET /v1/captain/offers/current` answers the open offer still in time, or null: the pay, the restaurant (name, location, distance), «الحي» and the trip, «تدفع للمطعم» (the items value, D26), «تقبض من الزبون» (the total), the preparation («جاهز», or the time it should be) and `fromOperations` («تعيين من العمليات»).
  Never the customer's name, phone or exact address before acceptance (C2).
- **The peak bonus on the offer (CA §8.2, AP §9.12.5, D15; slice 2.16):** the offer keeps the order pay as logged (`offers.pay`);
  `GET /v1/captain/offers/current` answers `pay` as that pay plus the peak bonus if it would apply now (`PeakBonusService.bonusFor` for the restaurant, `peakNow`) and `peakBonus` for «يشمل مكافأة الذروة +{المبلغ}» (null outside a window), and `order.offered`'s `offerPay` (the push) carries the pay with the bonus when the offer opened.
- **The answer (CA §8.3, §15):** `POST /v1/captain/offers/{offerId}/accept` and `/decline` (`@AppSignedIn()` with the captain token, `Idempotency-Key`).
  Another captain's or an unknown offer is `404 unknown_offer`;
  one no longer open or past `expires_at` is `409 offer_unavailable` («لم يعد العرض متاحاً»).
  Accepting needs the order still waiting for a captain and the captain still online without an active order;
  it closes the offer and assigns the order (`order.assigned`, actor the captain), so the captain is busy.
  Declining needs no reason (`order.offer_closed`, reason `declined`).
- **An offer past its time:** the order's next assignment expires it first, under the order's lock (through the same `close` as the timer), so a late worker never holds the order;
  the captain can no longer accept it, and the dispatch state shows it no more.
  A captain's own late offer still refuses a new one (`captain_has_offer`) until the timer runs, since closing it would lock another order.
- **«أقصى مبلغ أحمله» (C4, K2, CA §8.4; slice 2.15a):** the picker passes the order's pickup payment (`pickupPaymentOf`: the items value, D26) to `CaptainsService.candidates`, which greys a captain out with `above_max_pickup`;
  a handover passes none (they pay nothing).
  `assign` overrides that reason alone, and only with `dispatch.manual_assign_requires_accept` (an offer the captain can decline; a direct assignment is refused `captain_not_eligible`, owner decision 2026-11-27): the offer keeps `above_max_pickup` (`offers.above_max_pickup`, the log of the override), and `GET /v1/captain/offers/current` answers `aboveMaxPickup` as the captain's limit and the items value are when it is read (an edit during the offer warns too; never on a handover).
  The picker answers `assignsAsOffer`, so the panel offers the override only when it can work. for «المبلغ أكبر من الحد الذي حددته — اقبل فقط إذا كان معك ما يكفي».
- **«تسليم لكابتن آخر» (AP §9.3.2, CA §9.10.1; slice 2.12b, owner decision 2026-11-10: a manual dispatch):** `POST /v1/admin/orders/{orderId}/handover` (`captainId` and `reason`, operations' required note; `operations.manage`, `Idempotency-Key`) hands a `picked_up` or `arrived` order to a second captain: with `dispatch.manual_assign_requires_accept` an offer with `offers.handover` true, else the handover is theirs at once.
  `409 order_not_handoverable` (`OrderAssignments.handoverProblem`), `captain_not_eligible` with its reasons (the order's own captain is `busy`), `captain_has_offer`.
  The second captain must be eligible measured from the first captain's latest point (`CaptainsService.latestPoint`, the restaurant without one; C4 does not apply, they pay nothing), and the offer keeps the road distance to that point and the order pay.
  Under the order's lock a handover still open is replaced (owner decision 2026-11-11): its open offer withdrawn, or the assignment closed, both `replaced`.
  Audited as `order.handover`.
  `captainFault` (slice 2.13b, AP §9.7.6: «بخطأ من الكابتن» or «دون خطأ», null by default) passes to `startHandover`, which keeps it only while the first captain's «لا أستطيع إكمال الطلب» is open (null then counting as theirs) or their «طوارئ» is (slice 2.13c: null then counting as «دون خطأ», also when both are open; `handoverFault`).
  Accepting a handover offer assigns the handover (`assignHandover`) while it is still that offer's and the order picked up or arrived;
  declining, the timer and going offline close the offer and its handover (`close` passes the handover's reason, `ended` from the end hook).
  `GET /v1/captain/offers/current` adds `handover` (the first captain's name and latest point with its time) and answers `pickupPayment` 0 («لا تدفع شيئاً»).
  After the pickup the picker measures from the first captain and leaves them out.
  The dispatch state's `offer` carries `handover`.
- **Withdrawn (CA §7.5):** when the captain's online period ends (going offline, a suspension, a termination), `CaptainsService.onWentOffline` calls `withdraw`: the open offer becomes `withdrawn` and the order returns to «بحاجة لتعيين» at once.
- **Operations' cancellation (AP §9.3.2, CA §9.10; slice 2.8b):** `onModuleInit` registers `OrderAssignments.onCancel`, which `beforeEnd` runs before a cancellation, an outcome or operations' delivery (slice 2.12b): in that transaction, under the order's lock and before its own transition, the order's open offer (a handover's included, whose handover closes `ended`) is locked and closed as `withdrawn` (`order.offer_closed`, actor the admin), silently;
  the app shows «لم يعد العرض متاحاً».
  An offered order cancelled where no dispatch registered the hook fails rather than leave its offer open.
- **The timer (AP §8.3):** each offer sends its `QUEUES.offerExpiry` job in its transaction for `dispatch.offer_timeout_sec` (45 s) later;
  the worker's `OfferTimersWorker` runs `DispatchService.expire`, which acts only on an offer still open: `expired` («انتهت المهلة»), `order.offer_closed` with reason `expired`, actor `system`.
  A closed offer returns the order to «بحاجة لتعيين» (track `searching`) once its search has started, or to no track before (docs/domain/03).
  A job that starts before `expires_at` by the database's clock throws, so the queue tries again and the captain keeps the whole time.
- **C3 (AP §9.7.6, CA §7.4):** after an expiry, when the captain's last `captain.offer_expiry_offline_count` (3) answered offers of the current online period all expired, the captain goes offline (`CaptainsService.offlineForUnansweredOffers`, end reason `offers_expired`), never with an active order.
  A decline, an acceptance or going offline starts the run again.
  A retried job checks C3 again for an offer already expired, so a failure after the expiry never loses it.
- **Keys (architecture §5.3):** `idempotency_keys` per account (the admin's, or the captain's app account), with a hash of the command, the order and the offer, written in the command's transaction;
  a repeat within 24 hours answers the order's state or the offer, another command with the key `422 idempotency_key_reused`, also when two commands with one key run at once (the second's insert finds the key and rolls back).
  The captain's answers record its app installation on the order's event (`actor_device`, CA §15).
- **Grants:** the application role may change only `status` and `responded_at` of an offer (AP §9.7.4: every offer and its answer stay as logged).
- **Automatic dispatch (AP §9.12.6, CA §8.1; slice 2.15b):** `DispatchService.autoDispatchCity` is one pass over a city: `dispatch.mode` is read on every pass («يدوي» sends nothing; an open offer runs its time).
  The orders are `OrderAssignments.searching` (accepted or ready, no captain, track `searching`: search started and no open offer), the earliest search first, minus `manual_orders`.
  Each gets at most one offer per pass: the candidates (`CaptainsService.candidates` with the pickup payment, so C4's `above_max_pickup` is filtered out like every other reason), minus every captain ever offered this order (any kind; owner decision 2026-11-11: never twice) and every captain with an open offer, ranked by `ranking.ts` (`nearestThenFewestToday`: the distance to the restaurant from `GeoService.distancesTo`, following `pricing.distance_method`, then the orders assigned since the business day began).
  Under the order's lock (an offer past its time expires first) the order must still be assignable with its track `searching` and not in `manual_orders`;
  then `lockFreeCaptain`, a refusal moving on to the next captain.
  The offer is `kind` `auto` with no `offered_by` (a `CHECK`), the distance of the matrix, the order pay, its timer, and `order.offered` with actor `system`;
  `fromOperations` is false.
  With no captain left the order waits `AUTO_SEARCH_RETRY_MS` (30 s) before its next search (kept in the dispatcher's memory: a new leader searches sooner).
  The next offer after a decline, an expiry or a withdrawal comes at the next pass.
  «طلب بلا كابتن» opens as in every mode.
- **«مختلط» (AP §9.12.6):** before an offer, an order whose failed automatic offers (declined, expired, withdrawn; owner decision 2026-11-11) reach `dispatch.max_offers_before_manual`, or whose no-captain alert is due (`search_alert_at` or `no_captain_alert_at`), leaves automatic dispatch: a `manual_orders` row (reason `max_offers` or `no_captain_alert`, the failed count, the time; the application role may only insert) written under the order's lock, the order staying «بحاجة لتعيين» for operations.
  Checked again under the lock before each offer.
  A row is final: the order never returns to automatic dispatch, whatever the mode later.
- **Leaving automatic dispatch (slice 2.15c):** every `manual_orders` row is written by `moveToManual` under the order's lock, with `order.moved_to_manual` (status and track unchanged, its reason the row's; actor `system` for «مختلط», the admin for operations), which the relay sends to the panel only and which pushes nothing, so the board hears it.
  **«توزيع يدوي لهذا الطلب» (AP §9.3.2):** `POST /v1/admin/orders/{orderId}/manual-dispatch` (no body; `operations.manage`, `Idempotency-Key`) on an order before assignment (placed, accepted or ready with no captain; `409 order_not_assignable` otherwise) in «آلي» or «مختلط» and not already moved (`409 order_not_automatic`): a row with reason `operations` and `by` the admin (a `CHECK`: `by` exactly for `operations`), the failed automatic offers so far, audited `order.manual_dispatch`;
  answers the dispatch state.
  An open offer keeps its time (owner decision 2026-11-11);
  once it closes the dispatcher passes the order over and it shows «بحاجة لتعيين».
- **The dispatch state on the board and the detail (AP §9.2.1, §9.3.1; slice 2.15c):** `onModuleInit` registers `dispatchViews` with `OrderAssignments.useDispatchViews`, which ordering's `OperationsViews` reads for each card: the city's `dispatch.mode` now, the `manual_orders` row (reason, time), the automatic offers sent (`autoOffers`, «العرض {ن}») and, in «مختلط», `dispatch.max_offers_before_manual` (`maxOffers`, «من {م}»).
  The offers log, `GET /v1/admin/orders/{orderId}/offers` (`operations.read`), lists every offer of the order oldest first: the captain and their name, the kind, `handover`, the times, the answer and `responseSec` (an acceptance's or a decline's seconds; null for an expired, withdrawn or open offer).
- **Processes:** the API serves the routes (`DispatchModule`);
  the worker runs the offer timers (`DispatchWorkerModule`);
  the `dispatcher` role runs `AutoDispatcher` (`DispatcherModule`, architecture §4.4): every `DISPATCH_TICK_MS` (1 s) a pass over each active city it leads.
  A city's leader holds its session advisory lock (`dispatcher:<cityId>`) on one connection of its own;
  a lost connection or a stop frees every lock, and another dispatcher leads at its next tick.
  A stop (`onModuleDestroy`) resolves only once the connection has ended, so the lock is already free; a tick never waits on a broken connection (the flaky handover test of main run 45242432777, fixed in `fix/dispatcher-handover-flake`).
  Two leaders for a moment never offer one order twice: every offer is checked under the order's and the captain's locks.
- **The captain's acceptance and offer log (AP §9.7.4, §9.7.6, CA §11.1; slice 2.36a):** `acceptance(captainIds, window)` counts, of each captain's last `window` offers answered (`accepted`, `declined`, `expired`, by `offered_at`), those accepted, in one read;
  a `withdrawn` offer (the captain went offline first, operations ended the order) is no answer, in the picker's rate too.
  `answeredOffers(captainId, window)` gives the answered offers `acceptance` counts (slice 2.36b, «أدائي»);
  `captainOffers(captainId, limit)` gives the newest offers with the order, kind, handover, status and response time, for the profile's «سجل العروض».
- **The acceptance review (AP §9.7.6, §9.1.3, CA §11.1; slice 2.36b):** the worker's `AcceptanceReviewsWorker` (`DispatchWorkerModule`, which imports `NotificationsWorkerModule` for `AlertsService`) runs `AcceptanceReviews.run` every `ACCEPTANCE_REVIEW_MS` (a minute): for each active city's captains not terminated (`CaptainsService.reviewable`), the rate over `captain.acceptance_window_offers` answered offers (`acceptanceRate`, whole percent, null without one) opens operations' «مراجعة نسبة القبول» (`acceptance_review`, information, OWN and OPS, subject the captain with `captainName` and `rate`) below `captain.acceptance_review_pct` (`rateBelow`, compared before rounding; any number of answered offers counts, decided by us) and closes it once back at it or above, or once the captain is terminated.
  No automatic suspension in V1.
- **«الخريطة الحية» (AP §9.4, §6.2, architecture §6.2; slice 2.39, owner decisions 2026-11-19: one pull request, unstyled until the design):** `GET /v1/admin/live-map?cityId=` (`admin-live-map.controller.ts`, `live_map.read`: OWN, OPS, SUP; `404 unknown_city`) answers `LiveMap.read` (`live-map.ts`), read from each module's public service: the zones with their outlines (`GeoService.zoneOutlines`), the restaurants with a pin, neither draft nor terminated, with their state now (`MerchantsService.storefrontStates`, read together: `open`, `busy`, `paused`, `closed`, `holiday`, `suspended`; when they cannot be read it is logged and the map answers without its restaurants), every captain not terminated (`CaptainsService.mapCaptains`: the availability state, the cash blocks `closed_due` and `cash_limit`, the cash-limit usage, the newest real point of any online period whatever its age, so an offline captain shows the last known position and its time) with the order they carry, and the active orders placed to arrived (`OrderAssignments.active`) from the restaurant's pin to the customer's, `assignable` when accepted or ready with no captain and no open offer (this module's `offers`).
  The assignment from the map is the picker's `POST /v1/admin/orders/{orderId}/assign`.
  The worker's `LiveMapPublisher` (`DispatchWorkerModule`) publishes each active city's captains layer (`captainsLayer`, `mapCaptainBody`) on `ops_map:city.{city_id}` every `LIVE_MAP_PUBLISH_MS` (10 s) while real time is configured;
  a failure is logged and the next tick sends the whole layer again.
  Each worker process publishes (the payload is the same; fine for one worker).
  `CaptainsService.mapCaptains` and the restaurants' states are read in parallel;
  the publisher runs whether or not anyone watches (fine for Azaz; check Centrifugo's subscribers first when the captains number in the hundreds).
  The map's «Full» (AP §6.2) is the assign route's `operations.manage`;
  `live_map.manage` (OWN, OPS) guards nothing yet.

## Not yet

- The reassignment before the pickup is ordering's since slice 2.12a (the order then comes back to dispatch «بحاجة لتعيين»).
- The captain's location on the offer answers (CA §15; the order commands in `ordering` record it since slice 1.12), the open offer and the captain's phone, live position and cash in the order detail (AP §9.3.1), reading `dispatch.no_captain_alert_min` when the search starts rather than at acceptance.
- `offers` is not partitioned; partition it by month with the orders before its volume matters.
