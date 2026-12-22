# notifications module

> Moved here from `apps/server/src/modules/notifications/CLAUDE.md` on 2026-11-20. In these notes, a folder's `CLAUDE.md` (or "its `CLAUDE.md`") means that folder's file under `docs/code/` when there is one, otherwise the folder's own `CLAUDE.md`; the folder's own `CLAUDE.md` now holds only the rules for working there.

Push, in-app messages, real-time publishing and sound levels (architecture §4.2).
So far real-time publishing through Centrifugo, its connection tokens and its subscription proxy (architecture §6.1–6.2; RA §4.3; CU §4.3), the panel's alerts (AP §7.3, §9.1.3), and push on Android through FCM with the customer's stored notifications (architecture §8.1; CU §13–14; slice 2.3a).

## Rules

- **Centrifugo** holds the WebSocket connections;
  the API stays stateless (§6.1).
  Its channels are `infra/centrifugo/config.yaml`, mounted by the local `compose.yaml`, the tests (`src/centrifugo/test-centrifugo.ts`) and each environment's `infra/compose.yaml`;
  its secrets and subscription proxies come from the environment.
  A new namespace goes into that file, `NAMESPACE_PARTY` in `realtime-access.ts` and `channels.ts`.
- **Configuration** (`realtime-config.ts`), read at each call, each process what it uses: the API signs tokens with `CENTRIFUGO_TOKEN_SECRET` and its guard checks `CENTRIFUGO_PROXY_SECRET`;
  the API and the worker call Centrifugo's HTTP API with `CENTRIFUGO_API_URL` and `CENTRIFUGO_API_KEY`.
  Without them real time is off: the token routes answer `503 realtime_unavailable`, the proxy refuses every call, and the worker logs it and leaves the outbox as it is.
  In production a missing one stops the process at start (`requireRealtime`), since restaurant devices ring only through it (RA §4.3).
  No secret ships in an app (E7).
- **Connection tokens** (`realtime-tokens.ts`): `POST /v1/merchant/realtime/token`, `POST /v1/customer/realtime/token` and `POST /v1/captain/realtime/token` (`@AppSignedIn()`) and the panel's `POST /v1/admin/realtime/token` (`@SignedIn()`, its cookie on its own origin, so no secret is in the bundle) answer an HS256 JWT for 15 minutes (`CONNECTION_TOKEN_MINUTES`, as long as an access token).
  Its subject is the app or panel session, so Centrifugo's user is one device's or one browser's session;
  its `meta` is the party (`admin` for the panel) and the account, which Centrifugo passes only to the proxy (`include_connection_meta`).
  The app asks again when Centrifugo says it expired.
  A terminated restaurant's owners get `403 restaurant_terminated` (RA §5.5).
- **The subscription proxy** (`realtime-access.ts`): Centrifugo asks the API about every subscription, by namespace: `merchant` calls `POST /v1/merchant/realtime/subscribe`, `order` calls `POST /v1/customer/realtime/subscribe`, `captain` calls `POST /v1/captain/realtime/subscribe`, `ops` calls `POST /v1/admin/realtime/subscribe` (the proxies `merchant`, `customer`, `captain` and `admin`).
  The routes are `@RealtimeProxy()`: the guard compares `X-Centrifugo-Proxy-Secret` with `CENTRIFUGO_PROXY_SECRET` in constant time, so only Centrifugo calls them, and nginx answers them with 404 from outside.
  They stay out of the OpenAPI document (`@ApiExcludeEndpoint()`), so no client is generated;
  `src/http/openapi.test.ts` fails on any other route left out of the document, or a proxy route left in.
  The connection's session is checked as a request's is (`AppSessionsService.openSession`): an ended or unknown one is disconnected (`4501`, the client does not reconnect with it).
  The channel must be the session's own: `merchant:{restaurant_id}` the restaurant user's restaurant, unless it is terminated;
  `captain:{captain_id}` the captain's own;
  `order:{order_id}` the customer's order (checked by `ordering`, which registers it with `RealtimeAccess.allow`, since this module cannot read orders).
  A panel session is checked with `AdminSessionsService.openSession` (open, its account active, within its idle and maximum ends, without recording activity, so an open socket never keeps an idle session alive);
  `ops:city.{city_id}` takes a user who sees the board (`operations.read`) or receives alerts (OWN, OPS, FIN; `readsOps`, owner decision 2026-11-08);
  every user has every city in V1.
  Anything else is refused with `403`.
- **The captain channel** (CA §15, CA §4.9): the outbox relay publishes an order's event to `captain:{captain_id}` of the captain it is about (an offer's, or the one assigned).
  A captain's sign-in ends the other devices' sessions inside its transaction and calls `notifyEnded` after it commits, so their connections end.
- **Sessions that end** (`realtime-sessions.ts`, CU §5.4, RA §5.1): `AppSessionsService` tells its `onEnded` listeners once a sign-out, a sign-out everywhere or a refresh reuse commits (`AdminSessionsService` once a panel sign-out commits, and once a force sign-out, a disable or a TOTP reset commits: `endAll` returns the ids the team service passes to `notifyEnded`; a role change calls `notifyAccessChanged`, which disconnects the account's open sessions with `4001`, so the panel reconnects and the proxy checks the new roles, AP §6.1), and this module disconnects each session's connections through Centrifugo's `disconnect` API, without making the sign-out wait or fail.
  A session ended inside another module's transaction (`endAll`) is disconnected when that module calls `notifyEnded` after its commit.
- **Calling Centrifugo** (`realtime-publisher.ts`): `broadcast` (with an idempotency key, so a repeat within a few minutes is dropped) and `disconnectSession`, 2 s each.
  A failure throws `PublishFailedError`: `answered` when Centrifugo refused the call, not when it was out of reach, failed (any HTTP error status) or answered something unreadable.
  The outbox relay in `ordering` and this module's alerts and platform relays are the only publishers of state changes;
  `ordering`'s `OrderRoutes` publishes the captain's live position (`captain.position`) to `order:{id}` from the API, with no outbox, since a position is no state (slice 2.29b);
  the worker gets it from `NotificationsWorkerModule`.
- **History and recovery** (§6.1): each namespace keeps recent publications (`history_size`, `history_ttl` 10 minutes) and the apps' force recovery, so a client that reconnects with its offset gets what it missed;
  when it cannot, it fetches the full state (RA §4.3).
  `ops` forces none: the panel fetches the full state after every subscription (§10.3).
  Centrifugo's engine is memory, so a Centrifugo restart loses history, and clients fetch the full state.
- **The ops channel** (`ops:city.{city_id}`, §6.2, §10.3; owner decision 2026-11-08: every order event and every alert change): the orders' relay publishes each order event there (`ordering`'s `outbox-relay.ts`), and every alert raised, acknowledged or resolved is a row of `notifications.alert_outbox` written by `AlertsService` in the change's own transaction (E4; the application role inserts and may change only `published_at`).
  The worker's `AlertsRelay` (`AlertsWorkerModule`) publishes them every `ALERTS_RELAY_MS` (1 s; many modules' transactions write them, so a poll of the unpublished index wakes it rather than a job in each), as the orders' relay does: id order, `FOR UPDATE SKIP LOCKED`, idempotency key `alert-outbox:<id>`;
  an alert of the whole platform goes to every active city.
  An alert's publication is its type, the alert's id and its time, never its rule (some subscribers, SUP, do not receive it, AP §7.3);
  the panel reads the list and the board again, which answer what its roles see.
  `AlertsService.sync` takes a transaction, never the pool, so a change and its row commit together;
  the sweep opens one per subject.
  A row Centrifugo refuses is logged once.
  Browsers connect only from the panel's origin (`CENTRIFUGO_CLIENT_ALLOWED_ORIGINS` in each compose file).
- **The live map channel (`ops_map:city.{city_id}`, §6.2, AP §9.4; slice 2.39):** the panel's proxy (`admin`) lets in a session holding `live_map.read` (OWN, OPS, SUP; `readsOpsMap`), checked as `ops:` is.
  `dispatch`'s `LiveMapPublisher` (the worker) publishes each active city's captains there every 10 s as `{ type: "captains", captains }`, the same shape as `GET /v1/admin/live-map`'s `captains`, best effort and outside any outbox (a position is no state change).
  The namespace keeps no history: each publication is the whole layer, and the panel reads the map again on subscribing.
- **Platform broadcasts (RA §18, CA §15, AP §7; slice 2.4c, `platform-broadcasts.ts`, `platform-relay.ts`):** `PlatformBroadcasts.enqueue(tx, broadcast)` writes a row of `notifications.platform_outbox` in the change's transaction (E4; the application role inserts and may change only `published_at`): `platform.emergency_stop` (a city's stop started or ended, `active`) for the restaurant and captain apps and the panel, written by `ordering`;
  `platform.app_changed` (an app's `app.<app>.*` setting changed, `app`) for that app in every active city, written by `AppChangeBroadcasts`, which `SettingsService.onChanged` calls in the setting's transaction;
  `captain.availability_changed` (`captainId`; slice 2.13a) for one captain's own channel only, written by `CaptainAvailabilityNotices` in the transaction of a force offline or of a last order that ended the online period (`CaptainsService.onAvailabilityChanged`), which also queues the force offline's push with the reason (`captain.forced_offline` at once, `captain.forced_last_order` during an order; CA §14 #26), and C3's `captain.auto_offline` with the count (CA §7.4, §14 #3; slice 2.15b).
  C3 happens in the worker's offer timers, so the worker registers the listener too (`CaptainNoticesWorkerModule`).
  The worker's `PlatformRelay` (`PlatformRelayWorkerModule`, every `PLATFORM_RELAY_MS`, 1 s) publishes each row as the alerts relay does to every restaurant's `merchant:{id}` (`MerchantsService.restaurantIds`) and captain's `captain:{id}` (`CaptainsService.captainIds`) channel of the city, `ops:city.{id}` when `ops`, and `order:{id}` of each order the row names (the customer's tracking screen, AP §9.1.6 item 2), at most 500 channels per call, each call keyed `platform-outbox:<id>:<offset>`.
  A publication is its type and payload (`schema`, `active` or `app`, `at`): a fact the client reads again in full (the stop route, or `GET /v1/{app}/platform`), so a missed one is never the only copy.
  A browsing customer gets none until the `customer:` channel: the app reads the stop on opening.
- **Restaurant state changes (RA §18, §16 #3, #24, #25; slice 2.6a, `restaurant-state-relay.ts`):** the worker's `RestaurantStateRelay` (`PlatformRelayWorkerModule`, woken by each change's `QUEUES.restaurantStateRelay` job, and once a minute) takes `merchants.state_outbox` through `RestaurantStatusService.relayStateChanges`, queues the push of `restaurantStatePush` (the auto-pause, a pause that ended on its own while the restaurant takes orders again, busy mode's reminder, and operations' pause, resume and end of busy mode, #23; operations' suspension with its reason and reactivation, #23, slice 2.30c; the commission change to the owners only, #33, its rate by `percentOf` and its start by `dateOn` on the city's clock (`GeoService.cityTimeZone`); an admin's price change to the owners only, #21 «عدّلت FOX DROP سعر {الصنف}: {القديم} ← {الجديد}» with the amounts by content's `formatMoney` (fx's currencies, read once), and a bulk change or an import as one summary `merchant.admin_price_change_bulk` «عدّلت FOX DROP أسعار {العدد} من الأصناف» (slice 2.31, D17; the summary's words ours); source `merchants-state:<id>:<template>`, so a repeat pushes once) and publishes `restaurant.state_changed` (`schema`, `restaurantId`, `kind`, `values`, `at`) to `merchant:{id}` and `ops:city.{id}` (key `merchants-state:<id>`).
  A change with `endedAuto` resolves the restaurant's «مطعم أوقف تلقائياً» in a transaction of its own (`AlertsService.sync`), before the sweep would, unless an auto-pause holds the restaurant again by then (`RestaurantStatusService.isAutoPaused`: the row may be relayed late or again).
  Every device reads its status again on it.
  While real time is off the worker logs it and the rows wait, with their pushes, as the orders' outbox does.
- **Alerts (AP §7.3, §9.1.3; owner decisions 2026-11-07: slice 2.2 in two pull requests):** `notifications.alerts`, one row per alert, kept after it closes as the history.
  `alert-rules.ts` is the catalogue built so far: each rule's code, severity, recipient roles, subject (`order`, `captain`, `otp_pool`, `otp_number`) and whether it resolves itself;
  each later alert joins it with its slice.
  The module that owns a condition calls `AlertsService.sync(executor, subject, evaluated, open, now)` in its own transaction: it raises the codes of `open` not open for the subject and resolves the open ones of `evaluated` no longer in `open`.
  A partial unique index keeps one open alert per rule and subject, so two syncs at once leave one.
  A rule whose condition never clears (`away_from_address`, information) is raised once per subject and closes with its acknowledgment (an arrival away and a delivery away on one order are one alert).
  The subject's `details` (the order number, the captain's or the restaurant's name) go with every alert raised;
  `codeDetails` adds what one rule's alert carries (slice 2.13c: «طوارئ كابتن» the location sent, `latitude`, `longitude`, `locatedAt`, which the list answers as `location`).
  `GET /v1/admin/alerts?cityId=&state=open|closed` (`@SignedIn()`): the open alerts of the city and of the whole platform (`city_id` null) that the session's roles receive, by severity then age, or the latest 100 closed;
  `POST /v1/admin/alerts/{alertId}/acknowledge` («استلام», `@SignedIn()`) assigns it to the first recipient who takes it;
  a later call answers it with who took it, so it needs no `Idempotency-Key`.
  An alert the roles do not receive is `404`.
  The answer names who took it (`AdminSessionsService.names`).
- **«تغيير أسعار كبير» (`large_price_change`, information, OWN and OPS; slice 2.32a, `large-price-change-alerts.ts`):** raised by the listener `LargePriceChangeAlerts` registers with `MerchantsService.onLargePriceChange`, in the transaction of the restaurant's price edit or bulk change;
  its subject is the change itself (`price_change`, a fresh id per change, migration 0124), so each change is its own alert, closed by its acknowledgment (it never resolves itself);
  `details` carry `restaurantId` and `restaurantName`, which the list answers (`restaurantId` new, for «فتح سجل الأسعار»).
- **A captain application (AP §9.7.1, §9.1.3, CA §5.4, §14 #29; slice 2.34b, `captain-application-notices.ts`):** `CaptainApplicationNotices` registers with captains' `ApplicationsService.onChanged`, in the transaction of the submission and of every panel action: «طلب انضمام كابتن» (`captain_application`, information, OWN and OPS, subject `captain_application`, `captainName` the applicant's name) is open while the application is «جديد», so the panel's first action resolves it;
  the applicant hears the change silently in the status page's words (`captain.application_*`, a rejected document's `captain.document_rejected`), with the data `target: application`, its source named by the event.
  An applicant has no captain, so the recipient is `{ party: 'applicant', accountId }`: a `captain` push with the account and no captain (migration 0128 relaxes `push_devices_captain` and `push_messages_recipient`), sent to the account's captain-app devices without a captain;
  `PUT /v1/captain/push-token` takes an applicant's session.
- **Who syncs what:** `ordering` syncs an order's alerts (`order-alerts.ts` there);
  the worker's `AlertsSweep` (`AlertsWorkerModule`, every `ALERTS_SWEEP_MS`, 30 s) reads what no transaction of ours changes: the code senders' health (`OtpSenderPoolService.read`, through `OtpSenderPoolModule`; skipped in development, whose codes go to stdout with no number) for «لا يمكن إرسال رموز الدخول» and «رقم إرسال الرموز متوقف», each city's captains at their cash limit (`CaptainsService.cashLimits`, at current rates) for «كابتن بلغ حد العهدة», and each city's auto-paused restaurants (`RestaurantStatusService.autoPaused`, subject `restaurant` with its name) for «مطعم أوقف تلقائياً», resolved once operations resume it, and each city's stale rates (`FxService.staleRates`, subject `currency` with the id `<cityId>:<code>` and `details.currency`, which the list answers as `currency`) for «سعر صرف قديم» (`rate_stale`, information, OWN and FIN; AP §8.6, slice 2.20a, migration 0075 adds the subject), resolved by a new rate or once the currency is disabled.
  «مطعم متأخر في التسوية» is synced by `cashdesk`'s worker (its `CLAUDE.md`, slice 2.19f), which owns the statements.
  A subject it no longer sees (a number disabled, a captain terminated) has its alert resolved;
  a captain whose cash cannot be read keeps its alert as it was.
- **The new pay table's push (CA §14 #22, §12.5, AP §9.12.5, §10; slice 2.37b, owner decision 2026-11-19):** `PayTableNotices` (the API's module) hears captains' `onPayTableAnnounced` in the publishing transaction and queues to each captain of the city not terminated (a suspended one too) `captain.pay_table_change` «جدول أجور جديد يبدأ في {التاريخ}», silent, the date on the city's clock with its weekday and time (`payTableStart`: «الخميس 26/11/2026 الساعة 2:30 م»), data `target: pay_table` (the captain app opens «ملفي» and reads the pay table again), source per table and captain, kept a day.
  A city's first table, starting at once, announces nothing.
- **The peak window's push (CA §14 #23, AP §9.12.5, D15; slice 2.16, owner decision 2026-11-12):** the worker's `PeakWindowNotices` (`CaptainNoticesWorkerModule`, every `PEAK_NOTICES_MS`, 1 minute) reads each active city's windows running now (`PeakBonusService.activeNow`, each with the minute its occurrence started) and, for one that started within `PEAK_NOTICE_CATCH_UP_MS` (10 minutes, so a worker back from a short stop still announces it), queues to every active captain of the city (`CaptainsService.activeCaptainIds`: online or not, neither terminated nor suspended) `captain.peak_started` «مكافأة الذروة الآن: +{المبلغ} لكل طلب حتى {الساعة}», or `captain.peak_started_zones` with «في {المناطق}» for a window limited to zones, with the chime and the data `target: peak_bonus` (the app opens home).
  Its source names the captain, the occurrence's start, the amount and the zones, so the queue keeps it once (a raise during the window announces the new amount);
  it expires with the window.
  Money and times are formatted by content's `formatMoney` and `formatTime`.
- **The captain's cash pushes (CA §10.3–10.4, §14 #15–#17; slice 2.17d, `captain-cash-notices.ts`):** the worker's `CaptainCashNotices` (`CaptainNoticesWorkerModule`, every `CASH_NOTICES_MS`, 30 s) runs each active city on its own: `CaptainsService.sweepCustodyWarnings`, whose `custody_warning` `CaptainAvailabilityNotices` pushes in the warning's transaction («اقتربت من حد العهدة. سلّم النقد قريباً.», `captain.custody_warning`, the chime, source named by the captain and the warning's moment, `target: custody`);
  then `CaptainsService.cashReminders`: within `HAND_IN_REMINDER_CATCH_UP_MS` (10 minutes) of 22:00 on the city's clock (fixed, CA §10.3) and while the office is open (`GeoService.office`; none set, none sent), each captain holding cash from today above the tolerance hears `captain.hand_in_reminder` «عليك تسليم {المبلغ} اليوم. المكتب مفتوح حتى {الساعة}.» (the whole cash to hand in; source by the captain and that 22:00, expiring when the desk closes);
  and a captain whose `remitBy` is set hears `captain.cutoff_passed` «سلّم نقد أمس قبل {الساعة} لتستمر العروض» (source by the captain and `remitBy`, so once per cutoff, sent while the offers still continue, expiring then).
  Both open «عهدتي» (`target: custody`).
- **The captain's contract (AP §9.7.2, §9.1.3, CA §14 #28; slice 2.35a):** the worker's `CaptainContractNotices` (`captain-contract-notices.ts`, `CaptainNoticesWorkerModule`, every `CONTRACT_NOTICES_MS`, 1 minute) runs captains' `sweepContractPhases` for each active city and queues `captain.contract_phase` «بدأت {المرحلة} من {التاريخ}» (silent, `phaseLabels`: «فترة التجربة», «فترة الالتزام», «المرحلة المفتوحة», ours to confirm; the day by `formatDate`; data `target: contract`; source by the captain, the phase and its day) in the phase's transaction.
  `AlertsSweep.probations` syncs «نهاية فترة تجربة» (`probation_ending`, information) and its warning past the end (`probation_overdue`), OWN and OPS, subject the captain with `captainName` and `applicationId` (the list answers `applicationId` for «فتح العقد»), resolved once confirmed or the captain terminated.
  The same worker queues `captain.document_expiring` «تنتهي صلاحية {المستند} في {التاريخ}» (CA §14 #27, silent, data `target: documents`) once per document in force entering its notice (source `captain:document_expiring:<document>`), and `AlertsSweep.documents` syncs «مستند ينتهي» (`document_expiring`, information, OWN and OPS, subject the captain with `applicationId`) while one is within its notice or expired.
  «تفعيل» (`CaptainApplicationNotices`): on `active` the account's live captain-app devices get the captain (`PushDevices.bindCaptain`) and `captain.application_active` «مرحباً بك في FOX DROP!» goes to the captain.
- **Push tokens (architecture §8.1, `push-devices.ts`):** `PUT /v1/{customer,merchant,captain}/push-token` (`@AppSignedIn()`, `{ token, platform: 'android' | 'ios' }` (`ios` from slice 2.46, migration 0149), no `Idempotency-Key`: it sets a value) registers the app installation's token, its Firebase Installation ID (FID; `firebase_messaging` 17 deprecates FCM's registration tokens, and the sender targets `fid`), at every start, at sign-in and whenever Firebase registers it again: one `notifications.push_devices` row per app session, with the restaurant and role or the captain as the session had them.
  A token belongs to one live row: registering it ends any other (`token_moved`);
  a token FCM answers `UNREGISTERED` is ended `token_invalid`.
  `PushDevices.targets` gives a recipient's live tokens (a customer's account, a restaurant's devices or its owners' alone, RA §16 «Owners», a captain) (slice 2.24b: a push to the owners may name `reporter`, a restaurant user also reached, kept in `push_messages.account_id`, migration 0096; RA §16 #29) whose sessions are still open (`OpenAppSessions` from identity, a module of its own so the worker reads it without the API's routes), so a signed-out device gets nothing.
- **The queue (`push-queue.ts`, E4):** a module queues pushes with `PushQueue.enqueue(tx, pushes, now)` in the transaction of what they tell: `notifications.push_messages`, one row per push and recipient with the rendered text, the template, the level (the Android channel the app created for its sound, architecture §8.2), the priority, the data a tap opens (`target` and its ids, as strings) and `expires_at`: from `at`, the moment of what it tells (the queuing time when left out), `PUSH_TTL_SECONDS` later (10 minutes: a push about an order's step is no use later), or its own end (`expiresAt`, an offer's).
  So a backlog queued late keeps its time in «الإشعارات» and is never sent stale.
  Its `source` is unique, so queuing again adds nothing.
  `PushQueue.resend` queues again, as a new push, the latest of an order's pushes to a recipient among the templates the caller names («إعادة إرسال الإشعار»).
- **The push relay (`push-relay.ts`, `PushWorkerModule` in the worker):** every `PUSH_RELAY_MS` (1 s) claims the due rows in a short transaction (`FOR UPDATE SKIP LOCKED`, moving their next attempt `LEASE_MS`, 2 minutes, ahead so no other run takes them), then, outside any transaction, reads their devices and sends each to every live token of its recipient through `PushSender` (`fcm-sender.ts`, FCM's HTTP v1 API: a notification with the title `FOX DROP`, the body, `android.priority` and `channel_id`, the `apns` part and the data with `messageId`).
  **iPhones (slice 2.46; owner decisions 2026-11-20):** the `apns` part carries `apns-priority` (10 high, 5 normal), `apns-push-type: alert`, `apns-expiration` (the push's end) and `aps` with the channel's bundled sound (`ring_offer` `fd_offer_30s.wav` (the offer's loop written out for 29 s, since a push plays its sound once), `chime` `fd_chime.wav`, `cancellation` `fd_cancellation.wav`, `ring_order` `fd_new_order.wav`, else `default`; none when passive) and the `interruption-level` of `interruptionOf`: `passive` for a silent channel, `time-sensitive` for a captain's offer and the customer's arrival and door ping (CA §4.4, CU §4.4, §14 #4–#5), the offer `critical` (`sound.critical` 1, volume 1) while `APNS_CRITICAL_ALERTS` is `true`, which the owner sets once Apple granted the captain app the entitlement (K15) and its build carries it;
  else `active`.
  A campaign's push also carries `content-available: 1` (`wake`), so the customer app's background handler runs on an iPhone and its receipt counts (AP §9.11.4).
  A push that reached a device, or found none, is `sent_at` with its `devices` count;
  one whose devices all failed for a passing reason (`retry`: FCM busy, out of reach, 401, 429, 5xx) is tried again after `retryDelayMs` (2 s doubling to a minute) until it expires (`gave_up_at`);
  each outcome and its invalid tokens are written in a transaction of their own.
  FCM refusing the message itself is logged;
  `UNREGISTERED`, `SENDER_ID_MISMATCH` and an `INVALID_ARGUMENT` that names the target (`message.fid` or `message.token` in its field violations: a malformed FID) end the token;
  any other `INVALID_ARGUMENT` refuses the message, which is logged and ends no device.
  The sender signs a JWT with the service account's key (`jose`) for an OAuth token kept until 5 minutes before its hour ends;
  Google refusing the account (a revoked key, the API turned off) is logged and reported once per outage, and every push retries until it expires.
- **Mass pushes (AP §9.11.4; slice 2.27d, migration 0111):** marketing queues a campaign's pushes with `campaignId` and its own `title` (the relay sends `title`, else `PUSH_TITLE`), and `at` its time: a push whose `at` is ahead waits for it (`next_attempt_at`), and «الإشعارات» shows a push only once its time came, a campaign's only once sent or given up at its expiry (never a cancelled one).
  Each relay batch takes the due pushes of no campaign first and fills up with a campaign's (each claim on its own partial index, `push_messages_pending_plain` and `push_messages_pending_campaign`, migration 0113), and each batch reads the clock again (`drain` counts from its `now` the time it has run), so a push queued while thousands of a campaign are sent goes in the next batch and each lease counts from its own claim.
  `cancelCampaign` gives up a campaign's pushes not sent;
  `campaignCounts` answers each campaign's recipients, sent (FCM accepted it for a device: `devices > 0`) and delivered (`delivered_at`).
  The app acknowledges a push on arrival with `POST /v1/customer/push-receipts` (`{ messageId }`, the id in the push's data): `@Public()`, since the background handler has no session;
  the random id is its only key, it answers alike for any id, and only the first receipt of a customer's push counts (`acknowledge`).
  The app sends it on arrival whether the system showed the push or not: a mass push that arrives while the app is open is not shown (core_push's rule) but counts as «وصل» (owner decision 2026-11-27).
- **Configuration:** `FCM_SERVICE_ACCOUNT`, the Firebase service account's JSON key in base64, read by the worker only (E7: never in the repository or an app; the `deploy` skill says how the owner sets it on staging).
  Without it push is off: the worker logs it and the pushes wait and expire;
  production refuses to start.
- **«الإشعارات» (CU §13, §14: every push is also stored):** a customer's rows are their notifications: `GET /v1/customer/notifications` answers those of the last `INBOX_DAYS` (30, fixed), newest first, with the data a tap opens.
- The proof is `src/modules/ordering/order-realtime.test.ts`: a real Centrifugo, the API on a real port behind its proxy, and `centrifuge` clients.
- **The captain's suspension and operations' message (CA §14 #24, #26; slice 2.36a):** `CaptainAvailabilityNotices` pushes `captain.suspended` («أوقفت العمليات حسابك: {السبب}») and `captain.reactivated` («أعادت العمليات تفعيل حسابك»), with the chime, in the change's transaction (source by the captain and the moment), kept `CAPTAIN_NOTICE_TTL_MS` (a day) for a phone switched off;
  reporting's message route queues `captain.message` (the text as typed, the chime, `data.type` `captain.message`) with the admin's `Idempotency-Key` in its source (`PushQueue.queuedBody` answers a repeat), so a retry queues none.
  A timed suspension that lapses by itself pushes nothing (no write happens).
  The wordings are ours, to confirm with the owner.
- **Presence and «مطعم مفتوح بلا جهاز استقبال» (RA §4.3–4.6, §16 #27, AP §9.1.1, §9.1.3, architecture §6.1, §6.3; slice 2.42, `receiving-sweep.ts`):** the heartbeat is Centrifugo's ping every 20 s (`client.ping_interval`, `pong_timeout` 8 s in `infra/centrifugo/config.yaml`), and the `merchant` namespace keeps presence;
  each connection's user is its app session, so presence is per device.
  The worker's `ReceivingSweep` (`ReceivingWorkerModule`, every `RECEIVING_SWEEP_MS`, 20 s) reads each active city's restaurants but drafts and terminated ones: `RealtimePublisher.presence(merchant:{id})`, identity's `OpenAppSessions.merchantSessions` (each open session's device and role), merchants' `ReceivingDevicesService.recordPresence` of the devices on the channel, then counts the receiving devices (`isReceiving`: signed in, seen within 32 s, which is 60 s after its last heartbeat since Centrifugo drops a silent client 28 s after it, ringing (a cashier's always), at `app.merchant.min_version` or above) and runs `withoutDeviceStep` on the restaurant's state (open or busy) and `merchants.receiving.without_device_since`.
  A city's states are read together at the start of its turn (`MerchantsService.storefrontStates`, 2026-12-23), as the restaurants' account statuses are: the run judges every restaurant at its own `now`, and no lock is held.
  When they cannot be read the devices are still recorded and no alert changes.
  At `merchant.no_device_alert_min` the sweep syncs `restaurant_without_device` (warning, OWN and OPS, subject `restaurant` with its name), resolved by a receiving device or the restaurant no longer open, and queues the owners' `merchant.no_receiving_device` «لا يوجد جهاز يستقبل الطلبات في مطعمك الآن» once per stretch (source by the restaurant and the stretch's start, `target: devices`) in the alert's transaction.
  The stretch's start, the alert and the push commit in one transaction.
  Without real time it reads nothing and the alerts keep their state;
  restaurants it could not read are logged once per run.
  The restaurant is never paused for it (RA §4.6).
  A subject no longer listed is resolved.
  Proved with a real Centrifugo by `receiving-sweep.test.ts`.
- **Ring pushes and the ring setting (RA §4.4, §16; slice 2.42):** `PushDevices.targets` marks an owner's device with «الرنين على هذا الجهاز» off (`ringingOff`, merchants' `ReceivingDevicesService.ringingOff` by the session's device), and `channelOf` in `push-relay.ts` sends a restaurant's ring to `ring_order` (the app's channel with the bundled sound) or, on such a device, to `silent`.
  A captain's offer (`offer` level) goes to `ring_offer`, the captain app's channel with the bundled offer sound (CA §4.4, slice 2.43).

## Not yet

- `PlatformRelay` and `AlertsRelay` read the cities, restaurants and captains through the pool while their transaction holds a connection: two connections per run.
- The `customer:` channel (§6.2), with its first publisher;
  the cash desk on `ops:` with its slice.
  Tickets reach `ops:` as the platform broadcast `ticket.changed` (`apps` empty, `ops` true, `ticketId`; slice 2.23a, `support`'s `TicketSync`), and «تذكرة عاجلة» (`urgent_ticket`, subject `ticket`, OWN, OPS and SUP: the first alert SUP receives, so SUP now subscribes to `ops:` too; `urgent_dispute_ticket` for a pickup dispute's ticket, FIN too, slice 2.23b) is synced by `support` (its `CLAUDE.md`);
  the list answers `ticketNumber`.
  The platform broadcasts to customers (their `customer:` channel).
- Cities per role (the city scope of an admin account): `readsOps` lets a user into every city.
- «طلب موافقة تعويض» (`compensation_approval`, subject `compensation`; slice 2.22a) is synced by `marketing`'s `CompensationsService` in the request's and the decision's transactions.
- The other alerts of AP §9.1.3 (acceptance rate), with their slices.
- A restaurant's termination (slice 2.30c) keeps its sessions (the owners keep the money section, RA §5.5) and disconnects their real-time connections after it commits (`AppSessionsService.disconnectRestaurant`, through the `onEnded` listeners);
  the proxy refuses the channel after it.
  `restaurant.state_changed` carries no values for `commission_change`, `price_change` and `price_change_bulk` (`OWNERS_ONLY`): they are the owners' (RA §16 #21, #33, R10).
- Pushes of the events not built yet, with their slices (the templates are all in Content). Purging `push_messages` beyond the customer's 30 days, before launch.
- A Valkey engine for Centrifugo, so history survives a restart and several Centrifugo nodes share it.
