# D.22b The delivery address and the note in checkout

Status: Done · Tier: T1 · Branch: `feat/checkout-address`
Spec: CU U50, U51, U52, §7.1, §7.3, §7.4, §7.5, §10.3, §10.7, Appendix B; [design method](../process/design-method.md) §4, §5; [icons](../brand/icons.md) · Definition of done: CU §19 items 1, 5 and 6

## Goal

At the top of checkout the customer sees on a map where the order goes, changes it from the same panel as on the home, and fills two fields when the place is not saved. Names of places have their icons wherever a saved address is chosen.

## Plan

The approved drawing is `.claude/state/checkout/` (owner, 2026-12-30), on the owner's machine only, so this slice is built **locally**. Its `README.md` holds the decisions; its states are the names in `src/data.js`. This slice builds the group «العنوان» with `main1`, `pFamily`, `pNote`, `pNoTel` and `pLong`; what is under the note stays today's, unstyled, until D.22c. Everything changes at once: D.22d moves it.

**Tried first, at most 30 minutes:** the still map. `maplibre_gl` 0.28 has `takeSnapshot`, which needs a live map: a map without gestures stands in the card's place, and once it is idle its picture replaces it, kept in memory for that point. It is tried in a profile build on the owner's phone, in a list that scrolls. If the picture is late, empty or heavy, the live map without gestures stays, and the slice says what it costs. No other package, and no picture service.

1. **The map's picture** (`core_maps/lib/src/still_map.dart`, new, behind a provider in `location/still_map.dart`, as `pinMapProvider` is): a point, an optional second point, a size. The tiles have one look, a light one, so at night the picture is darkened with the design's values. Until it comes, and without a connection, the card has its calm ground with the pin. «© OpenStreetMap» stands on it always.
2. **The names and their icons:** two icons from Solar Linear with the ember, `work` and `family` (`core_ui/lib/src/icons.dart`, `docs/brand/icons.md`); `AddressLabel.family`; one function gives a saved address its icon: the house, the case, the family, else the pin.
   - In the card, in the choice of a name, and on each address of «أين نوصل طلبك؟» (`home/place_panel.dart`), whichever place opens it: the home, the first question, the restaurant's page, the cart, checkout.
   - «عناويني», which has no drawing yet, gets «الأهل» among its choices and nothing else.
3. **The address's card** (`checkout/address_card.dart`, new): the map with the estimate on it, the name with its neighbourhood, the street and what it is near, who receives it when that is another person, and «تغيير». The whole card opens the approved panel out of itself (`PlacePanelOrigin`). States: being located, not found, a point on the map, the current location.
   - From checkout the panel says «التوصيل إلى موقعي الحالي», has «إضافة عنوان», and its sign-in comes back to checkout.
4. **The form of a place that is not saved** (`checkout/address_form.dart`, new): «الشارع والبناء» and «بالقرب من»; «الطابق والشقة», «شخص آخر يستلم» and «توجيهات للكابتن» each behind its button; «احفظ هذا العنوان», then its name in two rows of two, and a field for «آخر».
   - What was typed is kept as today: it survives the sign-in and leaving the page.
   - «إزالة» on the other person clears both fields, so a number nobody sees is never sent.
   - The recipient's name follows the server's rule (letters, `profile/profile.dart`), not its length alone: today a name of digits is refused by the server with no field named.
   - The number is `FoxPhoneField` with two countries to choose from, Syria and Turkey (§7.3, the server's rule).
   - Each error stands under its field, comes with «تأكيد الطلب», and goes as the field is mended. A press brings the first one in sight.
5. **The note** (`checkout/note_part.dart`, new): the ready notes as chips that can be let go, and «اكتب ملاحظة» for the written one.
   - They are sent joined by «، » within 200 characters together, counted as the server counts, with what is left shown from 40 on.
   - «أرسلوا أدوات طعام» and «لا أحتاج أدوات طعام» take each other's place, by their codes in Content (`send_cutlery`, `no_cutlery`), so a changed wording changes nothing. `content.dart` keeps the codes.
   - A phone number is refused in the written note, after the field is left or on «تأكيد الطلب» (Q25).
6. **On «تأكيد الطلب»** (`checkout/checkout_screen.dart`): the address and the note are checked first, then the sign-in for a guest, then «أكمل بياناتك», then the far pin. A position worse than 100 m, from the phone, is no longer only an advice: the order does not go until its pin is set on the map, and the press opens the map there.
   - **The far pin** is a sheet with both points on the map and the distance between them; its «تغيير العنوان» opens the panel.
7. **Components** (`core_ui`): `FoxTextField.hint`; `FoxPhoneField` with a thin edge at rest; `FoxChoice` with an icon at the end and two in a row. Each with its case in the workshop.
8. **Pictures:** each state is a test of `checkout_address_layout_test.dart` that ends with `picture`; `local-run.mjs pictures checkout` draws them for the session and the `critic`.
9. **Docs:** `docs/brand/icons.md`, `docs/code` (`customer`, `core_maps`, `core_ui`), CU-5 and CU-6 in the checklist, `docs/runbooks/maps.md` when the picture needs anything of the style.

Size (workflow §3.1): 100 to 130 minutes and two or three compactions, measured against D.17 (one form with its components: 166 minutes, three) and D.20b (75, three). Apart from D.22c for §3.1's fourth reason: the whole screen has 75 states and would take 200 to 260 minutes and five compactions or more.

Files:

- `packages/core_maps`: `lib/src/still_map.dart` (new), `lib/core_maps.dart`, its test.
- `packages/core_ui`: `lib/src/icons.dart`, `lib/src/choice.dart`, `lib/src/text_field.dart`, `lib/src/phone_field.dart`, their tests and their cases in `widgetbook/lib/`.
- `apps/customer/lib/src`: `checkout/address_card.dart`, `checkout/address_form.dart`, `checkout/note_part.dart`, `checkout/far_pin_sheet.dart`, `location/still_map.dart` (five new), `checkout/checkout.dart`, `checkout/checkout_screen.dart`, `account/addresses.dart`, `account/address_form_screen.dart`, `account/addresses_screen.dart`, `home/place_panel.dart`, `content.dart`, `router.dart`.
- Strings and checks: `app_ar.arb`; `scripts/raw-values.mjs` (the new files join the designed); `scripts/smoothness/answers.mjs` (an address «الأهل»).
- `apps/customer/test`: `checkout_address_test.dart`, `checkout_address_layout_test.dart` (two new), `checkout_test.dart`, `addresses_test.dart`, `place_panel_test.dart`, `fixtures.dart`, `fakes.dart`.
- Docs: those of point 9.

Tests written first:

- **The icon of a name:** each of the four, a name of one's own that reads «الأهل», a label the app does not know; in the card, the choice and the panel, signed in from each place that opens it.
- **The card:** a saved address, a recipient, long texts, a point on the map, being located, not found, outside every zone; without a connection; another place chosen while the picture is on its way never shows the old one.
- **The panel from checkout:** a choice changes the place and the quote; one that fails keeps the place; the sign-in comes back to checkout; «إضافة عنوان» comes back with it.
- **The form:** only two fields at first; each button brings its fields; every error under its field and gone as it is mended; 2 and 3, 100 and 101 characters; a name of digits; a Syrian and a Turkish number, one of another country, one half typed; «إزالة» sends the account's own number; the four names and one's own; what was typed survives the sign-in.
- **The order of the checks:** a guest with a field missing is told before the sign-in; after it he confirms again with what he typed; 100 m and 101 m; a pin set on the map clears it.
- **The far pin:** both points, «نعم» sends, «تغيير العنوان» opens the panel, no permission and no position skip it.
- **The note:** two ready ones and a written one; the pair takes each other's place, also after the owner reworded them; 200 and 201 characters together; a phone number written with spaces; letting a ready one go; no ready notes when Content is not read.
- **Layout:** each state at 390×844 and 360×640, at 100% and 130%, by day and by night, with the keyboard open: nothing overflows or is cut, the field stands over the keyboard, every target is 48.
- **A screen reader:** the card as one button with its whole meaning, each field with its error, the choice of a name.

Checkpoints: the map tried; the components and icons; the names in the panel; the card; the form; the note; the checks on «تأكيد الطلب»; pictures; the phone; docs and evidence.

## Stopped at

Done: every point of the plan is built, with the fixes of the critique and the review. The still map was tried on an emulator only.

## Evidence

2026-12-30, on the owner's machine.

- **The check** (`node scripts/verify.mjs --changed`): passed whole on its first run, 3 min 41 s; the customer app's tests 1713 of 1713. The server's tests were skipped: nothing they read changed.
- **The still map:** `takeSnapshot` works; on an emulator 1.9 s for the first picture and about 0.9 s for the next ones. **Not tried on a phone:** none was connected, and the owner chose to go on without one. So the walk on the phone was not done and no movement was measured; what to look at is in the backlog, for D.22d's walk.
- **Pictures:** 66 (`local-run.mjs pictures checkout_address`), compared with the drawing. The critic, one round: seven findings, five fixed, two in the backlog (a long line that stays scrolled to its end, two buttons under their labels in a large text).
- **Three locked tests** were wrong in their setup and changed with the owner's yes: the restaurant's page has the button to another place only where it does not deliver, and it is pressed without scrolling; the point of the map has no accuracy; the full note is long enough for its count. No expectation changed.
- **Review:** `reviewer` (medium), two rounds. Three to fix and two minor, all closed: by night the map's ground was turned light; a pin that could not be checked was lost on «إعادة المحاولة» (`checkout_place_test.dart`); the word that opens the map for a loose position was missing; ready notes of 200 characters were called too long; the map's credit was placed by left and right. One minor is left, in the backlog. The night's ground has no test: the fake map replaces the real one.
- Took: about 85 minutes, with the waits for the owner; 4 compactions.

## Before deploying

The server of D.22a first. New staging APKs of the customer app.

## To check on staging

On a phone: change the place from checkout and from the home, and see the icons; save an address as «الأهل»; order to the current location as a guest with a field missing, and sign in after it; leave a note with both chips of the cutlery.

## Notes for the next session

- After D.22a.
- D.22c: the card of a place that was not checked needs its own line (backlog, D.22b).
- **Between this slice and D.22c** checkout is half designed: the top on its drawing, the rest unstyled. No app is released, and staging works throughout.
- Build it with `pictures` and `window` (workflow §5), and one short walk on the phone for the map.
- An address edited from its state «ناقص» (`pInvalid`) is D.22c's, with the other failures of sending.
