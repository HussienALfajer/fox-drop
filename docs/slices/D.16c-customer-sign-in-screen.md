# D.16c The customer app's sign-in screen

Status: Planned, after [D.16a](D.16a-sign-in-server-and-logic.md) and [D.16b](D.16b-sign-in-components-and-fox.md) · Tier: T0 (auth) · Branch: `feat/customer-sign-in-screen`
Spec: CU §5.1, §5.2, Appendix B; U3, U20, Q4, Q10, Q26 · Definition of done: CU §19 items 1 and 2 (CU-1 and CU-2 in the [checklist](../launch/dod-checklist.md))

## Goal

A guest writes a number, receives the code on WhatsApp, signs in and returns to what they were doing, on the approved screen, by day and by night.

## Plan

The approved drawing is the prototype `.claude/state/signin/v2/` (on the owner's machine only; look at it rendered, its code never enters the repository). Which fox stands in which state is the table in D.16b, but for one: a failure of our own server while asking for a code shows `code-not-sent`, and `offline` stands only for no answer (owner, 2026-12-25). The scene for our server's failure while a typed code is checked is open (below).

1. **Routes:** `signInFrom` leads to `/sign-in?from=…`; `_safeFrom` still guards the address. The router leaves a signed-in customer on `/sign-in` until the verified step ends; then the screen goes to `from`, and the existing redirect opens «أكمل بياناتك» for a new account. Closing returns to where the guest was, or home.
2. **Who leads here:** «تأكيد الطلب», the heart, orders, account, addresses, codes, notifications and the price report, each with its own title (`customerSignInReason*`, `customerGuest*`).
3. **Theme:** `foxTheme` by day and night, following the phone (Q26), for the whole app. Undesigned screens change colour and typeface with it.
4. **Layout:** the fox takes the height the card and the keyboard leave, never under the order pill or the close button.
5. **Strings:** the approved checkout title, `abroad_limit`, plural forms for `signInTryLater` (backlog). Sign-in strings nothing uses are removed.
6. **The one-colour icon** of the customer app, in its first screen slice (owner, 2026-11-28): Android's `monochrome` layer and iOS's tinted icon, the fox smaller and its body drawn on below the frame. Native builds run.
7. **Spec:** CU §5.2 and Appendix B take the approved drawing's differences:
   - The title says why sign-in is asked; at checkout «أكّد رقمك وبياناتك ليكتمل طلبك», with a pill of the restaurant and the total, hidden on a small phone.
   - The chip shows the calling code alone; the digits still missing show as dots.
   - Six digits submit by themselves; there is no «تأكيد».
   - «إعادة الإرسال» counts down in place; a late code has its own line and scene.
   - Attempts used up close the code until a new one is sent.
   - A verified step of about 2.4 s, then back; a new account is told its details come next.
   - «هذا الرقم غير مسجّل على واتساب، اكتب رقماً آخر».
   - Kept from the spec although not drawn: the last country used after the two pinned ones, the support contact at the daily limit, reading the clipboard on Android only.

Files (26):

- `apps/customer/lib/src/sign_in/` (10): `sign_in_screen.dart`, `phone_step.dart`, `code_step.dart`, `verified_step.dart`, `scenery.dart`, `order_pill.dart`, `reason.dart`, `messages.dart`, `clipboard_code.dart`, `default_country.dart`.
- The app and its strings (6): `router.dart`, `app.dart`, `checkout_screen.dart`, `heart_button.dart`, `delete_account_screen.dart`; `app_ar.arb`.
- Tests (5): `sign_in_screen_test.dart`, `checkout_test.dart`, `favourites_test.dart`, `notifications_test.dart`, `app_test.dart`.
- The designed-folders list of the raw-values check (1); the icon's configuration (4), images apart.

Tests written first (locked in the red phase):

- CU-1: a guest at «تأكيد الطلب» signs in and returns with the cart and the address kept and the quote refreshed; nothing is ordered until a second tap. This replaces the three tests that pin a guest staying (`checkout_test.dart`, `favourites_test.dart`, `notifications_test.dart`).
- CU-2: every reading problem and every refusal shows its own text and scene; the country picker; pasting the code; the Android clipboard.
- Each guest entry leads here and back; a new account goes through its details; closing keeps the cart; an outside `from` is refused.
- No overflow at 360×640 with 130% text.

Checkpoints: the red phase; the phone step; the code step; routes and return; the icon; spec and evidence.

Settled by the owner on 2026-12-25 and built in [D.16d](D.16d-ember-icons-and-faces.md): the worried faces of `code-wrong` and `offline`, the lighter waves at night, the outlined closed cells, the ember icons.

A closed cell differs from an empty open one by its fill alone, so whenever the code is closed the line under it says so and what to do.

Decided on 2026-12-25, when the build started:

- The owner skipped the critique of this plan by a second session and asked to build at once.
- The owner left the two open questions to the session, and approved changing `packages/core_auth` and its tests for the first note below. What was chosen:
  - **The country search with no result** says what to try: «لا دولة بهذا الاسم أو الرمز. جرّب جزءاً من اسمها بالعربية أو الإنجليزية، أو رمز الاتصال مثل 963.» The search reads all three, and only this line can tell the customer so; the bare sentence left them at a dead end.
  - **Our server fails while a typed code is checked:** the scene is `code-not-sent`, the text «تعذّر التحقق الآن بسبب عطل عندنا، وليس في رمزك. حاول مرة أخرى.», the digits stay, the cells are not red, and «إعادة المحاولة» checks the same code again. One scene stands for every failure of ours, so nothing new has to be drawn and approved; `code-wrong`, `code-expired` and `code-attempts-spent` would blame the code, `offline` would blame the connection, and the smiling `code-sent` would stand beside an error. Six digits submit by themselves, so a second try needs a button. No answer at all gets the same button, with `offline`.

## Stopped at

The red phase is done: the tests are written and fail because the screen is not there.

## Evidence

- `node scripts/verify.mjs --changed`:
- `/verify` against the local server with its development sender: every state by day, by night and on a small phone (outside the repository):
- Review (`critic`, `reviewer` at high, `security-reviewer`):

## Before deploying

New staging APKs of the customer app: the run book's note against building them ([staging cycle](../runbooks/staging-cycle.md)) then holds only for the captain and restaurant apps.

## To check on staging

On a real phone: a Syrian and a Turkish number, a wrong code, a late code, airplane mode, night. On a low-cost phone: the fox's smoothness, which no session can judge on this machine.

## Notes for the next session

- Start with `SignInController.requestCode` (D.16a's security review, low): let it ask for the number in `state.reading` instead of taking the field's text, so a code can only go to the number shown. Today a malformed paste (`+34 0044 7402 234567`, then a country picked) can still ask for another number than the one shown, and so would a screen that passes `reading.national` without a pick. It changes the method's signature and its tests in `packages/core_auth`, outside the file list above.
- The captain and restaurant screens are deferred whole (owner, 2026-12-25); 1.14h keeps waiting for them.
- «أكمل بياناتك» (CU §5.3) needs its own drawing by the design method. It does not hold this slice back: today's screen serves, with the theme, and is the next to draw.
- The guest's «طلباتي» and «حسابي» with the `key` fox are not in this slice: those screens are not drawn.
