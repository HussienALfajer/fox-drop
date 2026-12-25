# packages/core_auth

> Moved here from `packages/core_auth/CLAUDE.md` on 2026-11-20. In these notes, a folder's `CLAUDE.md` (or "its `CLAUDE.md`") means that folder's file under `docs/code/` when there is one, otherwise the folder's own `CLAUDE.md`; the folder's own `CLAUDE.md` now holds only the rules for working there.

Phone sign-in and the app session of the three Flutter apps (architecture §11.2, §15.1; CU §5.2–5.4, RA §5.2–5.3, CA §4.9).
The server side is the identity module (`apps/server/src/modules/identity/CLAUDE.md`).

## 2026-11-27: the sign-in screen deleted

The owner deleted the unstyled sign-in screen (`sign_in_screen.dart`, its refusal strings, `signInMessage`, `phoneFieldStrings` and their UI tests, `sign_in_message_test.dart`). The customer app has a new one since D.16c (`apps/customer/lib/src/sign_in/`); the captain and restaurant apps cannot sign in until theirs are built. The logic stays: `SignInController`, the session, App Check and the phone rules, in `lib/src/phone_rules.dart` with `test/phone_rules_test.dart` and `test/phone-cases.json` (the web's copy of the rules went). History: git.

## Layout

- `auth_party.dart`: `AuthParty`, one app's sign-in routes on the generated client (`CustomerAuth`, `MerchantAuth`, `CaptainAuth`), and `AuthRefusal`, a refused call with the server's `error`.
- `auth_scope.dart`: `AuthScope`, one app's providers (the party, the secure store, the session, the sign-in steps, the support numbers, the link launcher).
  Each app makes one as a top-level `final` in `lib/src/auth.dart`.
- `session.dart`: `SessionController` (the tokens and the device id in `core_storage`) and `AuthInterceptor`.
- `sign_in.dart`: `SignInController`, the steps' logic (no screen shows them yet; the customer's is slice D.16c).
- `countries.dart`: `LastCountry`, the country of the last number a code was sent to on this device.
- `phone.dart`: the number rules of CU §5.2 item 1 (`e164Phone`, `westernDigits`), over `phone_rules.dart`.
- `phone_rules.dart` (`phone_numbers_parser` 9.0.29, MIT, pure Dart): `foxReadPhone(input, picked)` gives a `FoxPhoneReading` (country, national digits, `grouped`, `e164` or one `FoxPhoneProblem`, `missing`, `prefix`, `switchedFrom`) on Google's metadata: clean (Western digits, separators and the bidi marks built from code points, a number out of pasted text), `+`/`00` or the bare code (after a 0 too), the picked region first among those sharing a code, the national prefix dropped unless it belongs to a valid number, then mobile, landline, short, long or a wrong prefix. A region whose mobile pattern is empty (Canada) treats its one pattern as mobile. It passes every row of `test/phone-cases.json` (an invisible mark is written `{U+XXXX}` there); a rebuilt web phone field must read the same file.
- `app_check.dart`: `startAppCheck`, Firebase and App Check from the build's values, and the token source `AppCheckToken`.

## The sign-in state (slice D.16a)

- **The reading:** `SignInState.reading` is the live `FoxPhoneReading` (`typePhone` at each change of the field, its whole text), and `problem` its `FoxPhoneProblem` once a code was asked for a number that is not a mobile, until the next action. A half-typed number lacks digits all along, so the reading's own problem is not an error to show.
  The text is read under the country picked, not the last reading's: `50051234` is a whole Falklands number on the way to a Saudi `500512345`.
  `selectCountry` keeps the bare digits typed, even those read as another country's number (`foxReadPhone`'s `moves: false`): `15123456789` under Syria reads as a United States number, and picking Germany gives the whole German one. A calling code typed with `+` or `00` goes, and with an unknown one the field empties. The digits a country was picked for stay in it when the field reports them again (`_settled`), and `requestCode()` takes no text (D.16c): it asks for `reading.e164`, so a code only goes to the number the state shows, even after a malformed paste; other text moves the country as before. The screen then sets the field's text to `reading.national`, or a typed `+963` would move the country back. A screen that rewrites the field to the national digits after a `+` number calls `selectCountry(reading.country)`.
  The field takes nothing while a call runs, so `phone` is always the reading's number.
- **The places not typed yet:** `foxPhoneLength(iso)`, the fewest digits a mobile of the country takes, as `missing` counts.
- **`codeClosed`:** true after `attempts_used`; `submitCode` then sends nothing, a refused resend leaves it closed, and a new code or «لديّ رمز من العمليات» opens it. `code_expired` does not close it: an emergency code may be open.
  From the number, `resend_wait` opens the code step with an open code: it may be an emergency one, and the server says so if it is used up.
- **`resendAt` is on this device's clock,** not the server's, the one countdown that is: the server sends a length (`resendAfterSec`), not a time, and the wait starts and ends on the same clock. The server's clock would not help: it is this one with an offset. A phone that corrects its time during the wait opens the button early, and the server then answers `resend_wait`, which starts the count again. One corrected backwards keeps it closed that much longer; «تعديل الرقم» and «إرسال الرمز» are the way round.
- **`verified`:** the third step, after `SessionController.start`; no action leaves it. The router sees `SignedIn` first, so the screen keeps itself up until its verified step ends (D.16c).
- **The starting country** (`scope.startingCountry`): the last one used, else `scope.defaultCountry` (the app's override; the customer app gives `phoneDefaultCountry` of `GET platform`, in D.16c), else `SY`. Both arrive after the screen opens: the field follows them until the user types or picks.
  The last one is kept in `scope.device` (`DeviceStore`, not a secret) under `sign_in.country`, beside the session, so it outlives a sign-out; an unreadable or unknown value counts as none, and a failing store stops nothing. `scope.lastCountry` is also the country picker's third pinned row.

## Rules

- **The device id (slice 2.25d, docs/domain/08):** `SessionController.deviceId` is the sign-in's `deviceId`: `scope.stableDeviceId` when it answers (the customer app's `main` overrides it with `customerDeviceId`: Android ID made a UUID by MainActivity's `com.foxdrop.customer/device` channel), else the installation's id kept under `device.id`, which the iOS Keychain keeps across a reinstall;
  a source that throws falls back to it.
  The captain and restaurant apps keep the installation's id (one device per captain, the restaurant's device registration).
- **Two clients per app,** both from `apiClient` (`client.dart`): the party's client carries no interceptor (its calls run before a session exists, or renew it);
  the app's `coreApiProvider` client carries `scope.interceptor`.
  Never put the interceptor on the party's client: a 401 of a refresh would refresh again.
  `receiveTimeout` (20 s) stays above the server's 10-second wait for the WhatsApp sender, or a slow send would read as no answer and «لديّ رمز من العمليات» would never show (a test pins it).
- **One refresh at a time** (architecture §15.1): `SessionController.refresh` shares one call between callers.
  A try waits `refreshTryTimeout` (3 s);
  one with no answer, or the proxy's 502, 503 or 504 without an API error (`AuthRefusal.unanswered`), is tried again with the same token only while `refreshRetryWindow` (7 s) has not passed since the first try, so every try reaches the server within its 10-second grace (`REFRESH_RETRY_GRACE_SECONDS`);
  a later try would be a reuse that ends the session.
  A `401` ends the session (`other_device` for a captain signed in elsewhere, `ended` otherwise).
  Any other failure keeps the session.
- **The access token** is renewed `refreshAhead` (1 minute) before it expires, on this device's clock: `AuthParty.localExpiry` moves the server's expiry by the answer's `Server-Time`, so a wrong phone clock neither refreshes at every call nor sends expired tokens.
  A `401` on a call renews once and repeats the call;
  `401 other_device` ends the session at once.
- **Stored as one value:** the tokens and the account id are one JSON value under `session`, so a crash never leaves a new access token beside a used refresh token;
  an unreadable value starts signed out.
  The device id is its own key and outlives sign-outs.
- **Never stuck:** Dio does not await an interceptor's handlers, so every path of `AuthInterceptor` calls its handler, errors included;
  `SignInController` turns any failure into a refusal (`AuthRefusal.failed`), never a busy screen.
- **Presentation apart from logic** (design stop): a sign-in screen only reads `SignInState` and calls `SignInController`;
  every string comes from `core_l10n`, refusal codes included (the new screen maps them).
- **«لديّ رمز من العمليات»** (RA §5.2, CA §4.9; owner decisions 2026-11-07): `offersOperationsCode` in the captain and restaurant apps;
  after `503 unavailable` it opens the code step with no code sent, with «اتصال بالعمليات» from `GET /v1/{party}/contact`.
  A `429 resend_wait` at the number opens the code step too: a code is still open, such as an emergency code, which a request never replaces.
- **«انضم ككابتن»** (CA §5.1; slice 2.34a): the join flow calls `requestCode(join: true)` (the deleted `SignInScreen(join: true)` also titled the steps so), which `SignInController` keeps for «إعادة الإرسال»;
  `AuthParty.requestCode`'s `join` reaches only `CaptainAuth` (the body's `join`), so a number without an account gets the code and its sign-in makes the applicant's account.
  The other apps never pass it.
- **App Check** (architecture §8.3.3 item 1; slice 1.14c, owner decisions 2026-11-07): each app's `main` awaits `startAppCheck()` and overrides `scope.appCheck` with its token source;
  `SignInController` asks it for a token before each code request, and `AuthParty.requestCode` is the only call that sends it, as `X-Firebase-AppCheck` (sign-in, refresh and the rest carry none).
  Firebase starts from `--dart-define` values (`FIREBASE_APP_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_PROJECT_NUMBER`, `FIREBASE_API_KEY`), never from `google-services.json`, so the Google Services Gradle plugin is not used.
  Android: Play Integrity in release;
  iOS (slice 2.46, `FIREBASE_APP_ID` the iOS app's, the entitlement `com.apple.developer.devicecheck.appattest-environment`): App Attest with the DeviceCheck fallback in release;
  the debug provider in debug (`kDebugMode`);
  the restaurant app on Windows and a build without `FIREBASE_APP_ID` send no token, and neither does a token that fails or takes over `appCheckTokenTimeout` (10 s): the server decides with `otp.app_check_required` and refuses with `403 app_check_failed`, shown as the generic error.
  The CI side and the owner's Firebase steps are in the `deploy` skill, «App Check».
- Tests answer the client with `FakeServer` (`package:core_auth/testing.dart`, for tests only) and override `scope.store` with `MemorySecureStore` (and `scope.appCheck` with a fake token source), so they need no server or device.
