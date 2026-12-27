# D.18c The four tabs and the delivery place

Status: In progress · Tier: T1 · Branch: `feat/home-tabs-and-place`
Spec: CU §6.1, §7.1, §7.2, §5.1, Appendix B; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md) · Definition of done: CU §19 items 1 (choosing a location) and 4

## Goal

The app opens on the approved screen: the bottom bar with its four tabs, «أين نوصل طلبك؟» with the fox, every answer of the zone check, and the panel that changes the place. It opens next time on the last place, without asking again.

## Plan

**Over the size of workflow §3.1 (31 files) by the owner's choice of 2026-12-27.** 10 of them are tests.

The approved drawing is `.claude/state/home/` (owner, 2026-12-27), on the owner's machine only and ignored by Git, so this slice is built **locally**. Look at the live page, `out/index.html`; the pictures `out/day-*.png`, `night-*.png` and `full-day.png` show an older bottom bar. Final: a **light** bar, the chosen tab in a **blue circle over its icon and word**, moving as «الجمرة». Ignore `alt/` and `out/alt*`. The states of this slice: `first`, `locating`, `denied`, `service`, `failed`, `server`, `outside`, `voteBad`, `voted`, `outsideUser`, `outsideNew`, `reload`, `norest`, and the guest's and empty tabs.

### Part 1: the bar and the tabs

1. **`core_ui`, the bottom bar** (`nav_bar.dart`, new): home as a circle of its own, the other three in one pill; the drawing's movement (`src/motion.js`), which survives quick repeated presses; a tab to a screen reader, with its place and whether it is chosen.
2. **The tabs** (`router.dart`, `home/shell.dart` new): a `StatefulShellRoute` with `/`, `/search`, `/orders` and `/account`. Each tab keeps its place. What opens over them (a restaurant, the cart, an order, the sign-in) covers the bar, as today. Every existing address, redirect, `returnTo` and `_shownPlace` keeps its meaning; a notification that opens an order still has home under it.
   - The phone's back: what is open over the tab, then the tab back to «الرئيسية», then out of the app. «الرئيسية» pressed again scrolls to the top.
3. **A guest on «طلباتي» or «حسابي»** sees the invitation with the fox (`sign-in`) instead of being sent to the sign-in screen (CU §5.1, owner 2026-11-24). `/notifications`, `/codes` and the pages under `/account/` still redirect. A signed-in customer without orders sees `no-orders` with «تصفّح المطاعم».
4. The contents of «البحث», «طلباتي» and «حسابي» stay undesigned: only their app bars lose the back arrow. «المساعدة» and «الشروط والخصوصية» leave the home and are in «حسابي», for a guest too.

### Part 2: the place

1. **Asking** (`home/ask_view.dart`, new): one view with a scene, a title, a line, one main button and one other, as in `askHtml` of `src/screen.js`, whose texts are the approved ones **except the thanks: «شكراً، وصلنا صوتك»** (owner, 2026-12-27; nobody is told later, so the app does not promise it).
   - Three failures of the phone, each with its own button: no permission (the map first), the location service off (opens the phone's setting, then tries again on return), no position. The fourth is no answer from the server.
   - A vote that did not arrive says so, and can be sent again. Today the failure is silent.
   - A signed-in customer outside the zones is offered their addresses first, then the vote.
   - After a sign-in that began here, the panel opens on the customer's addresses.
2. **The place pill** (`home/place_pill.dart`, new) on the scenery: «التوصيل إلى» with the address's label, else the neighbourhood's name. It opens the panel. Today a tap on the place asks for the position again.
3. **The panel** (`home/place_panel.dart`, new): the current location, the map, then the saved addresses, those outside every zone closed with «خارج منطقة التوصيل حالياً» (CU §7.3); for a guest, the line that offers the sign-in. The addresses that cannot be read say so, and the rest of the panel works.
4. **The last place is remembered** (`location/last_place.dart`, new; owner, 2026-12-27), on the device: the point, its accuracy, its neighbourhood, and the saved address it came from. Only a served place is kept.
   - On opening, the home shows at once with it and the zone check runs again behind; a check that now says otherwise shows its own view, and no answer keeps the place (the kept home of CU §4.5).
   - The accuracy is kept so checkout still asks to correct a loose one (§7.4), and the far-pin check (§7.5) still protects an order sent from elsewhere.
   - Signing out, a closed account and another account on the phone forget the address and its label; the point stays. A deleted address is forgotten as today, and an edited one follows its pin.
5. **Spec, in the same pull request:** CU §2 a decision for each change (the tabs' shape, the remembered place, the thanks), §6.1, §7.1, §7.2, Appendix B; CU-1 and CU-4 in the checklist; `docs/code` for the app.

Files (hand-written, 31; generated files, goldens and documents apart):

- `packages/core_ui` (5): `lib/src/nav_bar.dart` (new), `lib/core_ui.dart`, `test/nav_bar_test.dart` (new), `widgetbook/lib/navigation.dart` (new), `widgetbook/lib/main.dart`.
- `apps/customer/lib/src` (14): `router.dart`, `home_screen.dart`, `home/shell.dart`, `home/tab_guest.dart`, `home/ask_view.dart`, `home/place_pill.dart`, `home/place_panel.dart` (five new), `location/delivery_point.dart`, `location/position.dart`, `location/last_place.dart` (new), `scenery/scenery.dart`, `search/search_screen.dart`, `orders/my_orders_screen.dart`, `account/my_account_screen.dart`.
- Strings and checks (2): `app_ar.arb`; `scripts/raw-values.mjs` (`home` joins the designed folders).
- `apps/customer/test` (10): `tabs_test.dart`, `ask_view_test.dart`, `place_panel_test.dart`, `last_place_test.dart`, `home_layout_test.dart` (five new), `location_test.dart`, `my_account_test.dart`, `my_orders_test.dart`, `search_test.dart`, `support.dart`.

The keys `open-search`, `open-my-orders` and `open-account` move to the tabs, so the tests that only pass through them do not change.

Tests written first:

- **CU-1, CU-4:** a guest by location and by map; each answer of the zone check; the vote sent once per point, failed and sent again, then thanked; each of the four failures with its button; the return from the phone's settings tries again once.
- **Tabs:** each keeps its scroll; the order of the back button; a guest's two invitations and the way back after the sign-in; a link to an order, to an address and to a code, signed in and as a guest; the update screen covers the tabs.
- **Remembered place:** opens without a question; an unserved answer replaces it; no answer keeps it; another account never sees the first one's label or address; a loose accuracy still asks at checkout; a damaged stored value is an empty one.
- **Panel:** a closed address cannot be chosen; a guest's line; a failed read; an answer that arrives after a newer choice is dropped.
- **Layout:** no overflow at 360×640 and at 130% text; a target of 48; reduced motion; the bar's golden per state by day and by night.

Checkpoints: the bar; the tabs; the guest's tabs; the asking views; the panel; the remembered place; spec and evidence.

## Stopped at

Built, reviewed and seen on the emulator (2026-12-28), on `main` with D.18b in it. Left: the owner on their phone and their word on what was not drawn (below). The pull request stays a draft until then.

## Evidence

- `node scripts/verify.mjs --changed` in the cloud: hooks and scripts, design values, format, Dart analysis and every Flutter test of the eight packages passed. Its web step needs Chromium, which that machine does not have: CI runs it.
- The same on the final tree on the owner's computer (2026-12-28), web step included: «the checks of the change passed», 5 min 55 s; then two tests more, their two files run alone (88 passed).
- The customer app's tests: 551, of them 156 in the five new files. Tests first: the tabs' and the bar's were partly written with their code, and the place's after it, not before as the plan asks. The tests of what the review found were run against the code before the fix and failed there.
- `reviewer` (medium, two rounds): one blocking finding (a position arriving while the panel closes took the home away with it), five to fix, four minor; then one to fix and three minor. All fixed.
- `critic` (one round) on 63 pictures of 21 states drawn by the app's widgets, at 390×844 by day and by night and at 360×640 with 130% text, beside the approved drawing: nothing that stops a customer, five findings, all fixed and rendered again. The pictures used another typeface.
- **The emulator** (2026-12-28, Android, the real app and the local server, with a proxy that delays and refuses answers): 70 pictures of every state of the plan but «تعذّر تحديد موقعك الآن», by day, by night and at 360×640 with 130% text. The bar settles on the last of four quick presses, the panel goes back into the pill, the phone's back goes panel, tab, home, out, and the app opens again on its place. Found there and fixed: the map waited for the phone's position, unlike the drawing; and an error of the server over a kept list showed the bare text. Once in some twenty openings Android said the app did not respond, as it started in the second the emulator's screen changed its size; two repeats did not.
- `critic` on those pictures (second round): nothing that stops a customer, two findings, fixed and rendered again: the panel names what failed before the advice, and a failed vote on a short phone with large text keeps the first half of its line. `reviewer` (medium, third round): nothing blocking, one to fix (this file) and three minor, all fixed: the kept list no longer flashes on «إعادة المحاولة», the pill's mark fills while a pin is checked over an open home, and one more test.

## Before deploying

The server of D.18a first (migration `0153`), as before any customer app built after it. Then new staging APKs of the customer app.

## To check on staging

On a phone: the first opening with the permission given, refused, and with the location service off; a place outside the zones, the vote, then the vote in airplane mode; the four tabs as a guest; change the place from the panel; close the app and open it.

## Left for the owner

Their phone, and their word on what was not drawn (below). Then the roadmap, `gh pr ready` and auto-merge.

## Notes for the next session

- Outside Azaz, a phone trial needs an entry file that is not committed and overrides `positionSourceProvider` with a point in Azaz (36.59, 37.046).
- The restaurants below the pill keep today's undesigned look until D.18d, and the order's and the cart's bars until D.18e. The home shows them over the tabs' bar.
- **Not drawn, decided here; show them to the owner:**
  - a point chosen on the map outside every zone is «النقطة المختارة», since «موقعك الحالي» is true of the phone's position only
  - when the phone no longer asks for the permission, the second button is «فتح إعدادات التطبيق», without an icon
  - a customer with saved addresses and no permission has a third button, «اختر من عناوينك»
  - a choice that fails inside the panel is told there, and the place stays
  - a pin confirmed on the map while the phone's position had already opened the restaurants: they stay until it is checked, and the pill's mark fills
  - «البحث» without a place asks for one, as drawn; the messages of CU §6.2 are not shown over a question
  - a guest whose restaurants did not load is not offered the sign-in; the line there says «عنوانك محفوظ», which for a guest is a point and not an address
- **More files than the plan** (58 hand-written): the home's logic is in `home/place.dart` and its shared parts in `home/parts.dart`; `scenery_card.dart` came out of the sign-in; `my_orders.dart` reads again behind its list; the kept home, the categories and checkout follow a place that shows before it is checked; and the tests of the screens that open from the home.
- `core_ui` gained what the plan did not name: the outlined button and `FoxMark`, and `FoxPress` is exported.
