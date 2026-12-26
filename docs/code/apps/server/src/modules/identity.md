# identity module

> Moved here from `apps/server/src/modules/identity/CLAUDE.md` on 2026-11-20. In these notes, a folder's `CLAUDE.md` (or "its `CLAUDE.md`") means that folder's file under `docs/code/` when there is one, otherwise the folder's own `CLAUDE.md`; the folder's own `CLAUDE.md` now holds only the rules for working there.

Users of the four products, their sign-in and sessions (architecture §4.2).
So far: the admin panel's accounts, first sign-in, sign-in, sessions, roles and permissions, the guard on every route and the admin team (AP §5.1–5.3, §6, §9.15; architecture §10.3, §15.2);
the apps' phone sign-in with a WhatsApp code, tokens and sessions, served to the customer, restaurant and captain apps (architecture §8.3.1–8.3.2, §15.1; CU §5.2, §5.4; RA §5.1–5.3; CA §4.9), with the restaurants' owners, cashiers and devices and the captains' sign-in accounts.

## Rules

- **Sign-in name** (owner decision 2026-11-05): an admin account has an email, a phone or both, and signs in with either.
  Emails are stored in lower case;
  phones are taken in international form only (`+` or `00`), so no country is guessed (`sign-in-name.ts`).
- **Nothing secret in clear** (architecture §10.3, §15.3): passwords are Argon2id;
  phones and TOTP secrets are AES-256-GCM encrypted with `IdentitySecrets` (`secrets.ts`), phones with a keyed hash to find them by;
  backup codes are stored as a keyed hash;
  setup and session tokens as SHA-256.
  The keys derive from `IDENTITY_ENCRYPTION_KEY` (32 bytes in base64).
  `identity.test.ts` reads the stored rows and the audit events and fails on any secret in clear.
- **A customer's own number** (`CustomerAccountsService.phone`, exported): decrypted for two callers only: the captain's active order (CA §9.5, C10: «اتصال بالزبون»), which gives it only while the order is that captain's and active, and the customer's own `GET` and `PUT /v1/customer/profile`, which give the session's own account its number for «حسابي» (CU §13, slice 2.25b).
  The panel shows it masked.
  Any new caller needs the same limits.
- **Other modules' phones:** a module that keeps a phone number, such as a customer address's contact number, encrypts it with `PhoneCipher` (exported), the same key as identity's own phones.
  The `phone` and `deviceId` request schemas are exported for their routes.
- **Shown once:** the setup token only in the link the command prints, each TOTP secret only in the enrolment that made it (a new call makes a new secret), the backup codes only in the setup's answer, the session token only in the cookie.
  Tokens and codes travel in bodies, the cookie or a URL fragment, never in a path.
- **First OWN** by the server command only (AP §5.3): `pnpm --filter @fox-drop/server admin:create-owner --email <email>` locally, `node dist/modules/identity/create-owner-command.js --email <email> --phone <phone>` (either or both) in a deploy.
  It prints the link with `ADMIN_PANEL_URL`, to stdout, never to the logger.
  Run again with the same name while that owner is still pending, it expires the open links and prints a new one (`admin_account.setup_link_reissue`), so a lost or expired link never locks the platform out;
  any other case refuses.
- **Roles and permissions are rows** (AP §6.1): `admin_roles`, `admin_permissions` and `admin_role_permissions`, which the application role can only read, so only a migration changes them.
  `permissions.ts` lists the codes for the type of `@RequirePermission`, and `admin-team.test.ts` keeps the rows equal to AP §6.2–6.3.
  An account's roles are `admin_account_roles` rows, revoked and never deleted;
  its permissions are the union of its roles', read at every request, so a role change applies at once.
  `admin_accounts.roles` is deprecated: migration 0004 copied it into rows and emptied it, and a later migration drops it.
  `AdminRole` in the settings catalogue must stay equal to `admin_roles` (the same test).
  Owner decision 2026-11-05, approving three readings AP §6.2 leaves open: OPS holds `restaurants.create`;
  FIN holds `restaurants.statements` and `captains.money` without `restaurants.read` or `captains.read`;
  DATA has no `restaurants.read`.
- **Route access:** `RouteAccessGuard` checks every route (`@Public()`, `@SignedIn()`, `@RequirePermission()`, `@RealtimeProxy()`, all in `src/http/access.ts`) and puts the session on the request for `@CurrentAdminSession()`.
  No session answers `401`, a missing permission or a route that declares nothing `403`.
- **Admin team** (AP §5.2–5.3, §9.15), OWN's `admin_team.manage`: create (a pending account and its setup link), change roles, a new setup link for a pending user (owner decision 2026-11-05, so a lost or expired link never strands an account), disable (sessions and open links end at once) and enable, force sign-out, reset TOTP.
  Links are returned as a token the panel puts in its setup link, after `/setup#token=`.
  Owner decision 2026-11-05: an action that would leave no active OWN is refused (`last_owner`), and nobody disables themselves (`own_account`);
  every team action takes the `identity.owners` advisory lock, then checks again that the actor is active and holds `admin_team.manage` (`actor_not_allowed`, `403`).
- **TOTP reset** (owner decision 2026-11-05): the TOTP, the unused backup codes and every session end at once, and the account becomes `totp_reset`.
  A `totp_reset` link enrols TOTP again with the password the account already has;
  a wrong password counts towards the lockout (`lockout.ts`).
  The enrolment issues 10 new backup codes.
- **Setup link:** valid 24 hours (fixed, `SETUP_LINK_HOURS`), used once;
  a `setup` link only for a pending account, a `totp_reset` link only for a `totp_reset` one.
  Lock the account row before the link row, the order the team actions use, or the two can deadlock.
  The setup checks the password against `admin.password_min_length` and a TOTP code from the last secret offered, then activates the account and issues 10 backup codes in one transaction.
- **Argon2 is the costly step:** check a token or find the account before hashing, and never hash inside an open transaction except under the account's row lock, which the lockout needs.
- **Sign-in:** password and a 6-digit TOTP code or a backup code, in one request.
  A TOTP time step is never accepted twice (`totp_last_step`).
  Every refusal answers alike (`401`), a locked account included (owner decision 2026-11-05), and takes as long as a wrong password, so neither the answer nor its time shows whether a name has an account or is locked.
  Attempts on one account take turns on its row lock;
  `admin.login_max_attempts` failures lock it for `admin.lockout_min`.
  All settings are read at each attempt.
- **Sessions:** the cookie `__Host-fox_drop_admin` is HTTP-only, secure, same-site strict, `Max-Age` `admin.session_max_hours`.
  The server ends a session after `admin.session_idle_min` without activity or `admin.session_max_hours` after sign-in, read at each check, and records the reason.
  OWN's actions end sessions with `forced_sign_out`, `account_disabled` or `totp_reset`.
- **Audit:** `admin_account.create`, `.setup`, `.lock`, `.roles_change`, `.disable`, `.enable`, `.force_sign_out`, `.setup_link_reissue`, `.totp_reset`, `.totp_enrol`, `admin_session.sign_in` and `.sign_out`, `app_sign_in_code.emergency_issue`, each in the transaction of its change, with no secret in the before and after values.
  The actor role is every role held, sorted and joined (`actorRole`, owner decision 2026-11-05), such as `FIN,OPS`.
- **App sign-in, one engine for every app** (owner decision 2026-11-05): `AppSignInService` and `AppSessionsService` take the party (`appParties` in `schema.ts`: `customer`, `merchant`, `captain`).
  Each party keeps its own account table (`customer_accounts`, `merchant_accounts`, `captain_accounts`);
  a new party adds its table, its value in `appParties` and the `CHECK`s, and its routes.
  The request and answer parts the routes share are in `app-auth.ts`.
  Codes, sessions, refresh tokens and signing keys are shared, with a `party` column.
- **Code sender:** `CodeSender` (`code-sender.ts`) is the port of architecture §8.3.1. `FOX_DROP_ENVIRONMENT=development` gives `DevelopmentCodeSender`, which prints the code to stdout and keeps the last one per number for the tests, and refuses to be built elsewhere (`code-sender.test.ts`).
  Any other value gives `QueuedCodeSender` (`code-send-queue.ts`, W1, owner decisions 2026-11-06): the API pushes `{id, payload, deadline}` on the Valkey list `identity:otp:send:requests`, the number and the code encrypted with `IdentitySecrets`, and waits for `{id, result}` on the channel `identity:otp:send:answers` (one subscriber per process) for `SEND_ANSWER_TIMEOUT_MS` (10 s);
  no answer is `unavailable`, and the code rolls back.
  The wait holds the number's lock and a pool connection, so a process lets at most `MAX_WAITING_SENDS` (3) wait and answers `unavailable` at once beyond them, or while Valkey or the subscriber is not ready.
  The API never loads the WhatsApp library.
- **The otp-sender process** (`OtpSenderModule`, `otp-sender.service.ts`; architecture §4.4, §8.3.3 items 3, 8–10): takes the requests one at a time, drops one with less than `SEND_DEADLINE_MARGIN_MS` (3 s) left unsent and checks again before sending, so a code never arrives after the API gave up, answers `unavailable` while no number is connected, checks the number is on WhatsApp (`otp_whatsapp_numbers`, by keyed hash, only numbers on WhatsApp, again after 30 days), sends the one fixed message (`otp-messages.ts`, until Content's wordings exist), and answers once per chat whoever writes a message to the number (`writtenChat`: a person's own chat, real content only; a Valkey mark by the chat's keyed hash for 30 days, removed when the reply fails) pointing to `SUPPORT_WHATSAPP_NUMBER`.
  The pool, pacing, warm-up, health and alerts are below.
- **The sender pool** (W2, architecture §8.3.3 items 6, 7, 11, 12, 14; owner decisions 2026-11-06): one session per `otp_sender_numbers` row not disabled in `warming`, `active`, `standby` or `throttled` (`CONNECTED_STATUSES`);
  every 10 s (`supervise`) it ends rests and warm-ups that are over, connects new rows, closes disabled or stopped ones, and renews each open number's Valkey mark (`connectedKey`, 30 s) that the API's read uses.
  A request goes to the `active` numbers first, then the `warming` ones (`SENDING_STATUSES`; `standby` sends nothing), within them the one free soonest, then the one used longest ago, so they take turns;
  a failed send moves to the next number until the deadline.
  Each number is paced in memory (`otp.sender_per_minute_max`, the jitter of `otp.send_jitter_sec` after each send) and by its day (`otp.sender_daily_max`, the warm-up step's cap), counted in `otp_sender_daily_counts` by day in Asia/Damascus (`senderDay`), failed sends included.
  Warm-up: a step of `otp.sender_warmup_caps` every `otp.sender_warmup_step_days` (3) from `warmup_started_at`, then `active` (`warmup` in `otp-sender-pool.ts`);
  `warmup_started_at` is kept until the number is active, so pairing a number again (which disables its earlier rows) resumes it, and a number that was active stays active.
  Health: sends, failures and Baileys' delivery and read receipts (`messages.update`, `receiptOf`) per day;
  the last 20 sends, at least 10, failing 30% or more throttle the number for 60 minutes (`shouldThrottle`, in memory), then it returns to `throttled_from`.
  WhatsApp's 401 makes a number `disconnected`, 403 `banned` (`closedReason`).
  The alerts (`poolAlerts`): «رقم إرسال الرموز متوقف» while a number is disconnected, throttled or banned, «لا يمكن إرسال رموز الدخول» while none can send;
  a number in a connected state whose session is closed counts as stopped too.
  The pool's read shows both, and the worker's alerts sweep raises them in the panel's alerts (`OtpSenderPoolModule` exports the read for it);
  the otp-sender also sends them to Sentry (`reportAlert`): once each time a number stops (a session closed for `UNCONNECTED_ALERT_MS`, 60 s, included), and once each time the pool stops being able to send, never at the first supervision after a start, while the sessions open.
  The on-WhatsApp check and the send race the request's deadline: one that does not answer counts as that number failing (a late send may still arrive).
  Pairing a number again carries the day's counts to its new row.
  One otp-sender process runs: pacing and the throttle window live in its memory.
- **«أرقام إرسال الرموز»** (`otp-sender-numbers.controller.ts`, `OtpSenderPoolService`; AP §9.14, OWN): `GET /v1/admin/otp-sender-numbers` (`settings.read`) lists the numbers not disabled with their state, connection, warm-up, daily cap, counts of the day and the alerts;
  `PUT /{numberId}/status` (`active` or `standby`; active ends the warm-up and a throttle; `409 needs_pairing` for a disconnected or banned number) and `POST /{numberId}/disable` (`settings.manage`) answer with the pool and audit `otp_sender_number.status_change` and `.disable`.
  The otp-sender reads the states at every send.
  Pairing stays the command until the panel screen (design stop).
- **WhatsApp library:** Baileys (owner decision 2026-11-06), only in `whatsapp-baileys.ts`, behind `WhatsAppClient` and `WhatsAppConnect` (`whatsapp-client.ts`), loaded lazily by `OtpSenderModule`;
  tests use a fake.
  Its session lives in `otp_sender_credentials`, one encrypted row per library key;
  a removed key keeps its row with a null value (no `DELETE`).
  `orderedSession` runs the writes one after the other and `close()` waits for the last, so a restart never finds an older value.
  `keyStore` drops the `message-secret` entries that Baileys 7.2 began to write for every message (2026-12-26): only polls and edits need them, and their key names the person's number.
  The server image stays private (owner decision 2026-11-06, because libsignal was GPL-3.0). Since libsignal 7 (Baileys 7.2.4) that library and Baileys' own packages are MIT, so the owner can decide again.
- **Pairing** by the server command only, until the panel screen of §8.3.3 item 13 (design stop): `pnpm --filter @fox-drop/server otp:pair` locally, `node dist/modules/identity/otp-sender-pair-command.js` in a deploy (the `deploy` skill).
  It prints the QR code to stdout, keeps the new session in memory and saves the number and its session in one transaction once WhatsApp opens it.
- **Codes** (architecture §8.3.2): 6 digits from `randomInt`, stored as an HMAC bound to the number (`signInCodeHash`), with the number's keyed hash, the device and the expiry, compared with `timingSafeEqual`.
  One open code per number and app (a partial unique index on `(party, phone_hash)`);
  the resend wait is per number whatever the app.
  A request takes the number's advisory lock, ends the open code as `replaced`, and sends last, so a refused send rolls the new code back and releases its limits.
  A code is used only by the device that asked for it, except an emergency code, which has none.
  A wrong code counts at once;
  `otp.max_attempts` wrong ones end it.
  Every `otp.*` setting is read at each request.
  The answer to a code request is the same whether the number has an account or not.
- **Emergency sign-in** (W4, architecture §8.3.5, §22 item 1; owner decisions 2026-11-07): `POST /v1/admin/emergency-sign-in-codes` (`sign_in.emergency_code`, OWN and OPS; `emergency-sign-in.controller.ts`, `EmergencySignInService`) takes `captain` or `merchant`, the number and a required reason, after operations verified the person by phone.
  The number must belong to an account that may sign in (`signInAccount`, else `409` with its refusal).
  Under the code request's advisory lock it ends the number's open code as `replaced` and inserts a code with `issued_by` and `issue_reason` and no device (`app_sign_in_codes_device_or_issuer`: no device exactly when an admin issued it, never for a customer), valid `EMERGENCY_CODE_MINUTES` (10, fixed);
  the answer shows the code once.
  The sign-in accepts it from any device and runs as for a WhatsApp code.
  Audit `app_sign_in_code.emergency_issue` on the account, with the reason and never the code or the number.
  No `Idempotency-Key`: a repeat issues a new code, since a code is never stored to answer a repeat.
  While it is open, `requestCode` keeps it and answers `resend_wait` until it expires (owner decision 2026-11-07).
  Wrong attempts from any device count against it.
  `issued_by` references `admin_accounts`;
  the audit event carries the account's city;
  the answer is `Cache-Control: no-store`.
  The panel's unstyled `/emergency-code` page (slice 1.14a) serves until the design;
  the captain and restaurant apps offer «لديّ رمز من العمليات» when no code can be sent (slice 1.14; RA §5.2, CA §4.9).
- **Request limits** (architecture §8.3.3 item 2): rolling windows in Valkey sorted sets, checked and recorded in one Lua step (`request-limits.ts`), so parallel requests cannot all pass: the IP address per hour (every request it lets through counts, those refused later included; one it refuses does not, so `Retry-After` is honest), then, under the number's lock, the number per day and per hour and the device per day (only codes sent).
  Refusals answer `429` with `error` and `Retry-After`: `resend_wait`, `hourly_limit`, `daily_limit` (the number's or the device's, «تجاوزت عدد المحاولات المسموح…»), `abroad_limit` (below), `ip_limit`.
  `not_on_whatsapp` answers `400`, `unavailable` `503`.
- **App Check** (W3, architecture §8.3.3 item 1; owner decisions 2026-11-06, 2026-11-07): the three code routes read the `X-Firebase-AppCheck` header (`AppCheckHeader`, `AppCheckToken` in `app-auth.ts`).
  While `otp.app_check_required` is on (off until the apps send the token, slice 1.14), `AppSignInService.requestCode` refuses a missing or invalid token with `403 app_check_failed` right after the IP limit, which counts it, and before the restaurant refusals, the number's lock or any send.
  `FirebaseAppCheckVerifier` (`app-check.ts`, `APP_CHECK_VERIFIER`) checks RS256 against Firebase's public JWKS (cached 6 hours), issuer `https://firebaseappcheck.googleapis.com/<FIREBASE_PROJECT_NUMBER>`, audience `projects/<number>`, a subject and the expiry;
  no service-account secret.
  Without `FIREBASE_PROJECT_NUMBER`, or when the keys cannot be read, every token is refused (logged), so OWN turns the setting off to let codes through.
  The restaurant app's body may carry `platform`;
  `windows` has no App Check provider and passes with its device registration's signature instead (below).
  Tests use a local key set (`app-check.test.ts`) and a spy on the verifier.
- **Windows device registration** (RA §4.3, architecture §8.3.3 item 1; slice 2.44, owner decision 2026-11-20; `windows-devices.service.ts`, migration 0145): `POST /v1/merchant/devices/windows-pairing` (owners only, as «الأجهزة»; `Cache-Control: no-store`, no key) gives an 8-digit code valid `PAIRING_CODE_MINUTES` (10), at most `PAIRING_CODES_PER_HOUR` (10) per restaurant (`429 too_many`), stored in `windows_pairings` as a keyed hash (`pairingCodeHash`), audited `merchant_device.windows_pairing` without it.
  `POST /v1/merchant/auth/windows-registration` (public: before any sign-in) takes the code, the installation's `deviceId` and its Ed25519 public key (raw 32 bytes, base64), uses the code up under its row lock and keeps the key in `windows_devices` (one row per installation, with its restaurant and city; pairing again to the same restaurant replaces the key, to another is `403 other_restaurant`), audited `merchant_device.windows_register` with the code's owner as actor;
  `400 invalid_code` (wrong, expired or used, one answer) or `invalid_key`, `403 restaurant_terminated`, `429 too_many` after `PAIRING_ATTEMPTS_PER_HOUR` (10) tries from one IP address.
  While `otp.app_check_required` is on, a Windows code request passes only with `deviceSignature`: `signedAt` within `DEVICE_SIGNATURE_WINDOW_MS` (5 minutes) of the server's clock and the registered key's signature of `codeRequestMessage` (`fox-drop/merchant-code-request\n{deviceId}\n{phone}\n{signedAt}`);
  anything else is `403 app_check_failed`.
  A signature can be replayed within its window, as an App Check token within its hour;
  the limits still apply.
  The registration binds the PC to a restaurant but the sign-in does not check it: the code still proves the number.
- **The owner web portal's sign-in** (RA §17, §5.2–5.3, S14; slice 2.45a, owner decision 2026-11-20; `merchant-portal-auth.controller.ts`, `portal-sessions.service.ts`, migration 0146): `POST /v1/merchant/auth/portal/code` (`{ phone, browserId }`, public; the browser's random id the code is bound to) is the restaurant code request with `portal: true`: no App Check (a browser has none; architecture §8.3.3 item 1), and an owner's number only (`403 owner_only` for a cashier's, as `not_registered` and `restaurant_draft`, before anything is sent);
  the limits, the resend wait and the one open code per number and party hold as for the app (so a portal code replaces the app's open code).
  `POST …/portal/sign-in` (`{ phone, browserId, code }`, `AppSignInService.signInToPortal`; an emergency code too) uses the code up and, for an owner still not removed, starts an `identity.merchant_portal_sessions` row (the token as SHA-256, the browser, the user agent and IP, `expires_at` `merchant.web_session_days` after the sign-in, read then) and sets the cookie `__Host-fox_drop_portal` (HTTP-only, secure, same-site strict, `Max-Age` to the expiry), answering the owner and the expiry.
  `GET …/portal/session` and `POST …/portal/sign-out` (which ends the row `sign_out`, calls `notifyEnded` and clears the cookie) answer an app's token `403 not_in_portal`.
  A code keeps where it was asked for (`app_sign_in_codes.portal`): a portal code never signs in to an app (which would skip App Check), nor an app's code to the portal (`code_expired`);
  an emergency code serves either.
  A new portal sign-in from the same browser ends that owner's earlier session there (`new_sign_in`).
  The session answer carries the restaurant's name and its city's `timeZone` for the portal's times.
  A portal session is not an app session, so the portal is never a device (RA §4.6): no «الأجهزة» row, no push token, never counted by the receiving sweep (whose presence reads app sessions only).
  It ends at its expiry, at sign-out and at the owner's removal (`removeAccount` ends it `account_removed` in its transaction and returns its id with the devices');
  each request checks the account is an owner not removed whose restaurant lets it sign in (`mayUse`).
  **The guard:** a merchant request with the cookie and no `Authorization` header is the portal's: a route declared `@AppSignedIn({ portal: true })` (or `@AppSignedInOrGuest({ portal: true })`) gets `AppSession` with `portal: true` (its id the portal session's, its `deviceId` the browser), any other merchant route `403 not_in_portal`, an ended or expired cookie `401`, and a request whose `Sec-Fetch-Site` is anything but `same-origin` `403 cross_origin` (beside the cookie's SameSite=Strict, which lets sibling hosts through).
  Its `deviceId` is `portal:<browser>`, so a change audited from the portal never reads as an app device's.
  `merchant-portal.test.ts` lists the routes the portal reaches and fails on any other.
  The real-time proxy finds a portal session through `AppSessionsService.openSession` (a merchant session id with no app session row is looked up as a portal session), so the portal subscribes to `merchant:{id}` and its connections end with it.
- **Tokens** (architecture §15.1): the access token is an EdDSA JWT for 15 minutes (`ACCESS_TOKEN_MINUTES`), audience the party, subject the account, `sid` the session, `kid` the key.
  Keys are `app_signing_keys` rows, the private key encrypted with `IdentitySecrets`;
  a new one every 30 days (`KEY_ROTATION_DAYS`, owner decision 2026-11-05), created under an advisory lock, one load shared by concurrent callers;
  a key verifies until 15 minutes after its successor takes over;
  an unknown `kid` reads the keys at most every 10 seconds.
  Resolve the signing key (`AppSessionsService.signingKey`) and read the settings before opening a transaction: loading them takes a pool connection of its own, and a transaction waiting for a second one can exhaust the pool.
  The guard checks the token, then that its session is still open (a key read, `openSession`, which Centrifugo's subscription proxy uses too), so a sign-out applies at once (CU §5.4).
  The refresh token is a random token stored as SHA-256, used once;
  presenting a used one ends its session (`refresh_reuse`), which kills the whole family.
  Owner decision 2026-11-05: a used token presented again within `REFRESH_RETRY_GRACE_SECONDS` (10) of its first use, while it is still the session's `last_used_token_id` (no clock comparison between servers), is a retry whose answer was lost: it gets a new pair, and the session's unused token is marked `superseded_at`, so one token stays live;
  a superseded token presented later is a reuse.
  The refresh locks the session row, then the token, so refreshes of one session take turns and never deadlock.
  A server older than the grace ignores `superseded_at`, so never serve old and new versions side by side once apps refresh.
  A refresh also checks that the account is still active.
- **Customer account states:** `active` or `closed` («مغلق», D19; slice 2.25c).
  A blocked or review-stopped customer signs in to the same account (blocks live in customers);
  only closing frees the number.
  A closed account keeps its row and data with `closed_at`, `closed_by` (the admin; null when the customer closed it from the app) and `close_reason` (`customer_accounts_closed` ties them to the status), and its sessions all end at closing;
  a refresh refuses it (`accountIsActive`), and the sign-in reads the number's active account `FOR SHARE`, so a sign-in racing a closure waits for it and then creates the new account.
- **Closing and the account's line (AP §8.8, D19, CU §5.6; slice 2.25c, owner decisions 2026-11-17):** `CustomerAccountsService.close(tx, …)` runs in the customers module's transaction (under the line's ordering lock, after its active-order check): it locks the row, refuses `account_closed`, sets the closed columns, ends every session with `account_closed` and audits `customer_account.close` (the admin's actor and reason, or the customer as actor);
  the caller passes the ended sessions to `notifyEnded` after its commit.
  `changePhone` refuses a closed account (`account_closed`).
  The sign-in that finds no active account on a number but a closed one creates the new account with `lineage_id` the latest closed account's line (its own `lineage_id`, or its id) unless that line already has an open account (its customer moved to another number with «تغيير الرقم»: the number then starts a line of its own, decided by us), then calls the listener customers registers (`onRelinked`, through `AppSignInService.onCustomerRelinked`, since `CustomerAccountsService` depends on the sign-in) in its transaction, which moves the dues.
  `lineage(accountId, executor?)` answers every account of the line (the account alone when unknown);
  `phoneAccounts` adds the line to the number's accounts (the new-user rule), `customersByPhone` gives every account of a number newest first (the panel's search), `states` the status and closure of some accounts, `lines` every account with its line and whether it is open (the mass push's audiences, slice 2.27d), `isOpen` whether one is active.
  «حذف الحساب»'s fresh code (Q20): `sendCloseCode` asks the sign-in's code request for the account's own number and the session's device (its limits, resend wait and App Check apply), and `useCloseCode` checks and uses it up as the sign-in does (`AppSignInService.useCode`, sharing `useCodeIn`; a wrong attempt is committed).
- **Restaurant users** (RA §5.1, `merchant-accounts.service.ts`): `merchant_accounts` rows, an owner or a cashier of one restaurant, never created by sign-in (no self-signup);
  `addAccount` (OPS and the seed so far) takes a Syrian or Turkish mobile like the sign-in routes (`app-phone.ts`), refuses a number another account not removed holds (S6, `phone_taken`, under the number's advisory lock and a partial unique index; the same number, role and name on the same restaurant answers the account made) and audits `merchant_account.create` without the phone.
  **The wizard's step 6 (AP §9.6.3; slice 2.30a, `admin-restaurant-accounts.controller.ts`):** `GET /v1/admin/restaurants/{restaurantId}/accounts` (`restaurants.read` or `restaurants.owner_accounts`) answers the accounts (`accountsWithPhones`, owners first) with their numbers in full only for `restaurants.owner_accounts`, each such answer audited as a view (`merchant_accounts.view`, AP §14), and masked («+963 ••• 456», architecture §15.3) for any other reader;
  `POST …/accounts` (`{ role, name, phone }`, `addAccount` with `notTerminated`) and `POST …/accounts/{accountId}/remove` (`restaurants.owner_accounts`: OWN, OPS) add and remove one in any status but `terminated` (slice 2.30d, the profile's «الحسابات», AP §9.6.4), read in the write's transaction under the restaurant row's share lock (`MerchantsService.lockedAccountStatus`), so the status cannot change before it commits (`403 restaurant_terminated`);
  `removeAccount` sets `removed_at` from the service's `now` and ends the user's open sessions in the same transaction (`account_removed`, migration 0119; the controller calls `notifyEnded` after the commit), audited `merchant_account.remove`;
  past the draft the last owner stays (RA §5.1, `409 last_owner`; removals of one restaurant's users take turns on an advisory lock);
  each answers the list;
  no key (the add answers a repeat, the removal names its target; `404 unknown_restaurant`, `unknown_account`, `409 phone_taken`).
  **The devices (AP §9.6.4, RA §14.2; slice 2.30d, `restaurant-devices.service.ts`):** `GET /v1/admin/restaurants/{restaurantId}/devices` (`restaurants.read`) lists every device `MerchantsService.devices` names with the user of its latest session (signed in now, else the latest), `signedIn` and `lastSeenAt` (that session's last refresh, every 15 minutes while open, or its end);
  since slice 2.42 also `ringing` (always true for a cashier signed in on it), `connected` (signed in and seen on the channel within 32 s, 60 s after its last heartbeat);
  the owners' list also answers `withoutDevice` (the restaurant open with no receiving device, RA §14.2) and `deviceCheck` (the last check, `MerchantDeviceCheck`), and `lastSeenAt` takes the later of that and the channel's last sighting;
  `OpenAppSessions.merchantSessions` and `devicesOf` give the notifications worker the sessions' devices and roles.
  `POST …/devices/sign-out` (`{ deviceId | null, reason }`, `restaurants.owner_accounts`) ends the open sessions of the restaurant's users on that device or on all (`signed_out_by_operations`), audited `merchant_devices.sign_out` with the reason (never a number);
  the users stay (RA §14.2);
  nothing signed in is `409 no_device`, so a repeat changes nothing;
  no key.
  `everyAccount(id)` names every account the restaurant ever had (the change log).
  `ownerCount(restaurantId)` (the owners not removed) is registered with `MerchantsService.countOwnerAccounts` for the activation checklist (slice 2.30b).
  The restaurant and city are plain columns: `identity` reads the restaurant's status and its devices through `MerchantsService`, and `merchants` imports only types from `identity`, so there is no cycle.
  `restaurantByPhone(phone)` (slice 2.30c) answers the restaurant of the account not removed that signs in with an E.164 number, by its hash, for «المطاعم»'s search (reporting);
  the number is never answered.
  `AppSessionsService.disconnectRestaurant(id)` hands the open sessions of a restaurant's users to the `onEnded` listeners without ending them, once cashdesk's termination committed (their connections close; every request reads the status anyway).
- **The owners' «الموظفون» and «الأجهزة»** (RA §14.1–14.2, §18; slice 2.33, `merchant-staff.controller.ts`; owner decisions 2026-11-19): owners only (`403 owner_only`), never a terminated restaurant's (`403 restaurant_terminated`).
  `GET /v1/merchant/staff` answers `staff(restaurantId)`: every account not removed, owners first, with its number in full (the owner's own staff), the devices it is signed in on now and its last activity.
  `POST /v1/merchant/staff` adds a cashier only (`addAccount` with `notTerminated`; no limit, RA §5.1);
  `POST …/staff/{accountId}/remove` is `removeAccount` with `cashierOnly` (an owner's account is `409 not_a_cashier`: S5, owners through FOX DROP), its sessions ended at once.
  `GET /v1/merchant/devices` is the panel's list with `thisDevice`;
  `PUT …/devices/{deviceId}/name` is `MerchantsService.renameDevice` (audited `merchant_device.rename`, `404 unknown_device`);
  `POST …/devices/{deviceId}/sign-out` is `RestaurantDevicesService.signOut` with the owner as actor, ending with `signed_out_by_owner` (migration 0125, with the partial indexes `app_sessions_merchant_account` and `_device` the two lists read), the user kept, refused to a merchant actor whose restaurant is terminated under the restaurant row's share lock.
  The device goes straight back to sign-in (no reason screen).
  Each answers its list;
  no key, as the panel's.
  Audited with the owner as a `merchant` actor and the device.
  **From the owner web portal (slice 2.45c):** every route here declares `portal: true`, and two more serve «الأجهزة» there (owner decision 2026-11-20: the portal only lists them; the app is unchanged): `GET /v1/merchant/portal-sessions` (`PortalSessionsService.openSessions`: the restaurant's open portal sessions of owners not removed, the latest sign-in first, with the owner's name, the user agent, the sign-in and expiry and `thisSession`) and `POST …/portal-sessions/{sessionId}/sign-out` (`signOutByOwner`: ends one of them `signed_out_by_owner`, migration 0147, refused to a terminated restaurant read under the restaurant row's share lock, audited `merchant_portal_session.sign_out` with the owner, the device, the session and its owner's account; `404 unknown_session` for one not open or another restaurant's owners', so a repeat changes nothing; `notifyEnded` after the commit).
  Both are the portal's: after the owner checks, an app's token is `403 not_in_portal`.
  Neither takes a key.
  A portal session is never a device, so it stays out of `GET /v1/merchant/devices` (RA §4.6).
- **Restaurant sign-in** (RA §5.2, §5.5): architecture §8.3.2 lets RA §5.2 items 3–4 show their messages, and §8.3.3 sends codes to real users only, so the code request answers `403` `not_registered`, `restaurant_draft` or, for a cashier, `restaurant_terminated` without sending (`merchantSignInRefusal`);
  the IP limit still counts it.
  The sign-in checks again and refuses a status changed since, using up the code.
  A suspended restaurant signs in;
  a terminated one's owners too, and the `merchants` routes keep them to the money section.
  The status is read outside any transaction (a pool connection of its own): at the code request, the sign-in, every refresh and every request (`authenticate`), so a cashier's access ends as soon as the restaurant is terminated.
  `AppSession.merchant` carries the account's restaurant and role.
- **Captain accounts** (CA §4.9, `captain-accounts.service.ts`): one `captain_accounts` row per captain record, never created by sign-in;
  `addAccount` (OPS and the seed so far) takes a Syrian or Turkish mobile, refuses a number another captain holds (`phone_taken`) and a second number for a captain (`account_exists`), under advisory locks and unique indexes, and audits `captain_account.create` without the phone;
  `captainByPhone(phone)` finds the captain a number belongs to by its keyed hash (the cash desk's search, slice 2.17a).
  The captain is a plain column: `identity` reads the captain's status through `CaptainsService`, and `captains` imports only types from `identity`.
- **Captain sign-in** (CA §4.9; owner decision 2026-11-06): the code request answers alike for every number, as architecture §8.3.2 asks: every step runs (the limits, the resend wait, the code row), but only a captain who may sign in is sent the code (§8.3.3), so a number of no captain or a terminated captain gets nothing and a guessed code is a wrong code.
  Only `join: true` («انضم ككابتن», CA §5.1; slice 2.34a, owner decision 2026-11-19) sends to a number without an account, with every limit and App Check as any code;
  a terminated captain's number gets nothing either way.
  Once the right code proves the number, the sign-in refuses a contract ended since with `403 contract_ended`.
  A suspended captain signs in and sees the suspension.
  A terminated captain's sessions stop at once: the status is read at the sign-in, every refresh and every request (`authenticate`);
  the panel's «إغلاق الحساب» ends the session rows (`account_closed`) and makes the account an applicant's again (`ApplicantLookups.release`, slice 2.35b), so the same number signs in to apply again (C17).
  One device (K5): a captain's sign-in ends the sessions of their other devices with `other_device`;
  the old device's next call or refresh answers `401 other_device` (`SignedInElsewhereError`, `RefreshRefusedError.reason`), so the app shows «سُجّل دخولك من جهاز آخر».
  `AppSession.captain` carries the account and its captain.
  **During an active order** (CA §4.9, slice 2.12c): the sign-in refuses a captain with an active order (`CaptainsService.hasActiveOrder`, ordering's lookup) while another device of theirs is still signed in (`activeOrderElsewhere`, in the sign-in's transaction) with `403 active_order_elsewhere`, the code used up;
  the same device signs in again.
- **Applicants** (CA §5.1; slice 2.34a, migration 0126): the sign-in of a number without an account makes it a `captain_accounts` row with no captain and no city (`createApplicant`, in the sign-in's transaction, not audited, as a customer's first sign-in; `captain_accounts_applicant` ties the two columns; under the number's `identity.captain_phone:` lock `addAccount` takes, so an account added meanwhile is answered instead), which activation fills (2.35).
  A code request that sends nothing (`silent`) stores a random value no code matches, so a guessed code never makes an applicant, so the number keeps one account, its sessions and its accepted terms from the application on.
  The sign-in, `GET /v1/captain/auth/session` and their DTOs answer `captainId: null`.
  `AppSession.applicant` is true for it and `captain` null;
  `RouteAccessGuard` refuses it with `403 applicant` on every `@AppSignedIn()` route but those declared `@AppSignedIn({ applicants: true })` (`captain-sign-in.test.ts` calls every captain route with an applicant's token and names those it reaches) (the session, the sign-out, the terms' acceptance and the application's routes in `captains`);
  the guest routes serve it (and, slice 2.34b, `PUT /v1/captain/push-token`, for the application's pushes).
  `ApplicantLookups` (`applicant-lookups.ts`) registers with captains' `ApplicationPipelineService.useIdentity` the applicants' numbers (decrypted for the review page only, which masks them for a reader without `captains.manage`) and the admins' names.
  `«تسجيل الدخول»` sends it codes like a captain's;
  the emergency code (W4) refuses it (`409 not_registered`).
- **«تحرير الجهاز»** (AP §9.7.5, `captain-devices.controller.ts`, `CaptainDevicesService`; slice 2.12c, owner decisions 2026-11-11): `GET /v1/admin/captains/{captainId}/device` answers the captain's signed-in device (`sessionId`, `signedInAt`; K5: one at a time) or null, and `POST /v1/admin/captains/{captainId}/release-device` (`sessionId` the device the panel showed, a required reason) ends that session only, with `device_released` (the old device's next call is a plain `401`, so it goes back to sign-in), audited `captain_account.release_device` with the reason;
  both `captains.manage` (OWN, OPS).
  `404 unknown_captain` without a sign-in account;
  `409 no_device` when the session named is no longer open (released already, signed out, or a new phone signed in since), so a repeat or a late release never signs out the new phone, and it takes no `Idempotency-Key`.
  The captain stays online and keeps the order;
  the new phone signs in and reads the active order.
  The emergency code (W4) answers `409 active_order_elsewhere` for such a captain, since their sign-in would use the code up: operations release the device first.
- **Placeholder numbers** (slice 1.14, owner decision 2026-11-07): `placeholder-phone.ts` moves a restaurant user or a captain from one number to another in development and staging only (`wrong_environment` elsewhere; production changes numbers in the panel), under both numbers' advisory locks, audited as `merchant_account.phone_change` or `captain_account.phone_change` without either number;
  sessions stay.
  The command takes the new number on standard input (or `--to`), so a real one stays out of the shell history: `pnpm --filter @fox-drop/server placeholder:phone --party merchant|captain --from <number>` locally, `node dist/modules/identity/placeholder-phone-command.js ...` in a deploy (the `deploy` skill).
  The seed adds an account by role or captain only while missing, so it never brings the fake number back.
- **Restaurant devices** belong to `merchants` (`MerchantsService.nameDevice`, `deviceNamed`);
  `PUT /v1/merchant/auth/device` names the device, and `deviceNamed` in the sign-in and session answers tells the app to ask for the name (RA §5.2 item 5).
- **A customer's number and devices from the panel (AP §9.8, CU §5.4; slice 2.25b):** `CustomerAccountsService.changePhone` («تغيير الرقم», on the customer's request) takes a Syrian or Turkish mobile (`invalid_phone`) that no other active account has (`phone_taken`, also when a sign-in created one on it meanwhile: the open accounts' unique index), under both numbers' code-request lock (`identity.app_code:<hash>`), locks and ends the old number's open sign-in code (`replaced`; a sign-in holds that row, so one in progress commits first and its session ends here, and a later one finds no code), stores it encrypted with its keyed hash, ends every session of the account with `phone_changed` and audits `customer_account.phone_change` with the admin's reason and without either number;
  the account's own number again changes nothing.
  `signOutEverywhere(admin, accountId, now)` ends every session with `sign_out_everywhere` and audits `customer_account.sign_out_everywhere`.
  Both call `notifyEnded` after the commit;
  active orders are untouched.
  The panel's routes are the customers module's (`customers.manage`, and the special permission `customers.sign_out_everywhere`: OWN, OPS, SUP, migration 0103 and AP §6.3).
- **A customer's devices (slice 2.25d):** the customer app's `deviceId` survives a reinstall (`core_auth`'s `stableDeviceId`), so its sessions are where the device block reads the phone: `deviceSightings(accountIds, executor?)` groups every customer session (open or ended) on the devices those accounts used, by device and account, served by the partial indexes `app_sessions_customer_account` and `app_sessions_customer_device` (migration 0105).
  The customers module owns the rule and the lifts.
- **App sessions:** one per device and app: a new sign-in on a device ends the device's earlier session (`new_sign_in`).
  Sessions never expire with inactivity (CU §5.4);
  they end on sign-out, sign-out everywhere, or refresh reuse.
  `AppSessionsService.endAll` is the call for blocking, closing and forced sign-out, inside their transaction;
  it returns the ids it ended, which the caller passes to `notifyEnded` after its commit.
  The `onEnded` listeners (the real-time disconnect, registered by notifications) hear every end once it commits, so a device signed out stops receiving at once.
- **App routes:** `@AppSignedIn()` with `@CurrentAppSession()`, or `@AppSignedInOrGuest()` with `@OptionalAppSession()` for a route guests may call too (no `Authorization` header runs it as a guest) (`src/http/access.ts`);
  `RouteAccessGuard` reads `Authorization: Bearer <access token>` and checks its audience against the route group's party.
  No valid token answers `401`;
  an app route outside an app group `403`.
- **Time:** services take `now` and never read the database clock, so tests move time by passing it.

## Every country (slice D.11a, owner decision 2026-11-24)

- **Any country's mobile:** `app-phone.ts` holds `isAppMobile` (E.164, then today's Syrian `+9639…` and Turkish `+905…` rule, else `libphonenumber-js/max` says `MOBILE` or `FIXED_LINE_OR_MOBILE`, in its canonical form: `+9630944…` is refused, or one phone would have two hashes) and `appPhone`, the Zod string every app route and the panel's and owners' account forms share (through `app-auth.ts`'s `phone`).
  The address's contact number keeps today's rule (`syrianOrTurkishPhone`, exported): the owner widened sign-in only (U3).
  Today's Syrian and Turkish rule stays because the metadata refuses some numbers it took (`+96391…`, `+96392…`), so nothing taken before is refused.
  The server takes E.164 only; the apps normalise what is typed (`core_auth`'s `phone_rules.dart`).
- **The daily limit abroad:** a number outside +963 and +90 (`signsInAbroad`) counts against `otp.number_daily_max_abroad` (3) instead of `otp.number_daily_max`, on the same Valkey key and window, refused as `daily_limit` (architecture §8.3.3 item 2).
- **The cap on all codes abroad (slice D.16a, owner decisions 2026-11-28 and 2026-12-25):** one key, `identity:otp:abroad`, counts the codes to every such number over the last 24 hours, against `otp.abroad_daily_max` (100): the customers', the restaurants' and «انضم ككابتن»'s. It is one more limit of the same `RequestLimits.reserve`, so it is atomic and given back when no code was sent.
  It comes last in the list: a person at their own limit hears `daily_limit` or `hourly_limit`, anyone else `abroad_limit`.
  A captain request that sends nothing (a number of no captain) counts and is refused like any other, or the answer would tell the number is no captain's. So captains' sign-in has its own key, `identity:otp:abroad:captains`, with the same maximum (security review, owner decision 2026-12-25): in the shared one, one address could close every app to foreign numbers in three hours without one message. A full captains' count leaves them the emergency code.
  Rolling, never the business day: that is geo's, and geo imports identity.
- **`attempts_used`:** the wrong attempt that reaches `otp.max_attempts` answers `attempts_used` (not `wrong_code` with 0 left); later attempts find no open code and read the number's latest code of the party: ended `attempts_exhausted` and asked for by this device, they answer `attempts_used`, else `code_expired` (a used-up emergency code has no device, so it answers `code_expired` to later devices and its end tells no one the number has an account).
  An open code whose attempts reach a lowered `otp.max_attempts` answers `attempts_used` too; a new code request opens a new code with its own attempts.
  The routes pass the refusal through as `400` with `attemptsLeft: 0`; the clients read it as `code_expired` until the new sign-in screen's code step.
- **Masks:** `maskedPhone` (`src/phone/masked-phone.ts`, re-exported here) shows the number's own calling code, such as «+44 ••• 123»; it replaced the four copies that knew only +963 and +90.
