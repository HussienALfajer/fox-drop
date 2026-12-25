# D.16a The sign-in's server part and logic

Status: Done · Tier: T0 (auth) · Branch: `feat/sign-in-logic`
Spec: CU §5.2 items 1 to 6, U3; [architecture](../architecture/08-notifications-and-sign-in-codes.md) §8.3.3 item 2; AP Appendix A · Definition of done: none alone; it prepares CU §19 items 1 and 2, closed by [D.16c](D.16c-customer-sign-in-screen.md)

## Goal

The server limits the codes sent abroad and tells the customer app which country to start with; `core_auth` gives the new screen everything it shows. Nothing is visible in an app yet.

## Plan

Owner decisions, 2026-12-25: the customer app only, the captain and restaurant screens are deferred whole; the cap is 100 codes a day, counted over the last 24 hours like the other code limits, not until the next business day.

### Checkpoint 1: the server and its contract

1. **Setting:** `otp.abroad_daily_max` (default 100, global, OWN) in the catalogue, Appendix A and the panel's labels.
2. **Limit:** one rolling 24-hour count over every number outside +963 and +90, for the three apps together, reserved with the other limits in the same atomic `RequestLimits.reserve` (`app-sign-in.service.ts`) and released when no code is sent. `signsInAbroad(phone)` already tells which numbers count.
3. **Refusal:** `abroad_limit`, 429 with `Retry-After`, apart from `daily_limit`: the person did not use up their own tries. The portal, which signs in by phone too, shows it with its own text.
4. **Default country:** `GET /v1/customer/platform` gains an optional `phoneDefaultCountry` (`SY` or `TR`), present only when the request carries a point whose city has `customer.phone_default_country`. Then `pnpm generate:api`.

### Checkpoint 2: the logic in `packages/core_auth`

5. **State:** `SignInState` carries the live `FoxPhoneReading` and its exact problem in place of `invalidPhone`, whether the code is closed (attempts used up, until a new code is sent), and a third step, `verified`, after the session starts.
6. **Starting country:** the last one used, then the default the app was given, then `SY`. The last one used is kept on the device and outlives a sign-out.
7. **Length:** `phone_rules.dart` gives the number of digits expected for a country, for the places not typed yet.
8. The captain's `join` and the operations code keep working: their screens come later on the same controller.

Files (19):

- Server and web (10): `identity/app-sign-in.service.ts`, `identity/app-sign-in.test.ts`, `settings/catalogue.ts`, `settings/app-platform.controller.ts`, `ordering/customer-platform.controller.ts`, `ordering/customer-platform.test.ts`; `apps/admin/src/locales/ar.json`; `apps/merchant-portal/src/session.ts`, `session.test.ts`, `locales/ar.json`.
- `core_auth` (9): `sign_in.dart`, `phone_rules.dart`, `auth_scope.dart`, `countries.dart` (new), `core_auth.dart`, `pubspec.yaml` if needed; `sign_in_test.dart`, `phone_rules_test.dart`, `countries_test.dart` (new).
- Docs: Appendix A, architecture §8.3.3 item 2, the backlog's item on the cap (closed), `docs/code` of identity and `core_auth`, and `packages/core_auth/CLAUDE.md`, which still names the deleted `sign_in_screen.dart`.

Tests written first (locked in the red phase):

- `app-sign-in.test.ts`: the cap holds across different numbers, devices and parties; Syria and Turkey are untouched by it; a code that was not sent gives its place back; parallel requests cannot pass it; a changed setting applies at once; the refusal carries `Retry-After`.
- `customer-platform.test.ts`: the country with a point, without one, and with a city that has not set it.
- `sign_in_test.dart`: each reading problem reaches the state; the code closes after the last attempt and opens with a new code; `verified` follows the session; no refusal, `abroad_limit` included, leaves the state busy; `resend_wait` still opens the code step.
- `phone_rules_test.dart`: the expected lengths; every row of `phone-cases.json` unchanged.
- `countries_test.dart`: the order of the starting country; it survives a sign-out; an unreadable stored value counts as none.

## Stopped at

Done: built, checked, reviewed (one low finding left to D.16c) and sent for merge. The owner skipped the plan's critique session (2026-12-25).

## Evidence

- `node scripts/verify.mjs --changed`: «the checks of the change passed», 1 min 57 s on the final code (21513a02), the server's tests replayed from the run before it, where they passed in 2 min 50 s.
- The first run failed: 12 server test files lost the database while it started («Connection terminated unexpectedly», in `beforeAll`); 1,117 tests passed. It did not happen again in the later runs, and its cause is not proven.
- Tests that failed first, then passed: `app-sign-in.test.ts` (53), `core_auth` (116).
- Review (`reviewer` at high, `security-reviewer`), three rounds each: nothing blocking or high. Fixed: captains' silent requests used up the shared cap (medium; the owner chose a count apart); a country picked after the digits lost some of them, then could send to another number than the one shown. Left: a malformed paste, low, first in [D.16c](D.16c-customer-sign-in-screen.md)'s notes; two operations items in the [backlog](../backlog.md).
- No screen changed, so no `critic` round; the panel's new setting was not opened in a browser.

## Before deploying

Nothing: no migration and no new variable. The setting starts at its default.

## To check on staging

The owner changes «otp.abroad_daily_max» in the panel's settings. The country and the refusal show with D.16c.

## Notes for the next session

- May run beside [D.16b](D.16b-sign-in-components-and-fox.md): no hand-written file is shared.
- The `geo` module imports identity; the cap therefore uses the rolling window and never the business day, which would close a cycle.
- A point outside every zone answers the nearest city's country, as the platform hours do (`GeoService.locate`). A locked test had assumed no country there; the owner approved changing it (2026-12-25).
- The plan's one count for the three apps became two (owner, 2026-12-25, on the security review): a captain's sign-in counts apart, with the same maximum, since it counts even when nothing is sent.
- For D.16c: how the screen feeds the field (`typePhone`, `selectCountry`), and what `codeClosed`, `verified` and `defaultCountry` promise, is in [`docs/code/packages/core_auth.md`](../code/packages/core_auth.md), «The sign-in state». `delete_account_screen.dart` still shows its generic failure for `abroad_limit`.
- `foxGroupDigits` stays as tested (Turkey 3-3-4), although the drawing shows 3-3-2-2.
