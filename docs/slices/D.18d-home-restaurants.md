# D.18d The home screen's restaurants

Status: Built, waits for the owner's look · Tier: T1 · Branch: `feat/home-restaurants`
Spec: CU §6.2, §8.1, §8.2, §8.4, §9.6, §4.5, §4.7, §5.5, §13 «الإشعارات», Appendix B; AP §9.11.2, §9.11.3; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md) · Definition of done: CU §19 items 7, 25 (favourites), 26 and 27 (their messages on the home)

## Goal

A customer with a place sees the approved home: search and the bell, one message when there is something to say, the banners, the categories that filter in place, the panel's sections, and all the restaurants with quick filters.

## Plan

**Over the size of workflow §3.1 (43 files) by the owner's choice of 2026-12-27.** 12 of them are tests. Two parts, each ending in checkpoints that are committed and pushed green, so a fresh session can take over at any of them.

The approved drawing is `.claude/state/home/` (owner, 2026-12-27), on the owner's machine only and ignored by Git, so this slice is built **locally**. Look at the live page, `out/index.html`; the pictures `out/day-*.png`, `night-*.png` and `full-day.png` show an older bottom bar and order card. Ignore `alt/` and `out/alt*`. The states of this slice: `home`, `user`, `loading`, `cat`, `catNone`, `fresh`, `bellNone`, `shut`, `stop`, `dues`, `hours`, `terms`, `offline`, `warns`.

### Part 1: the top of the home

1. **The scenery** shrinks to the home's height, with the fox of the hour (`morning`, `noon`, `evening`, `night`; `asleep` outside the platform's hours; `emergency-stop`), by the city's clock and not the phone's.
2. **Search and the bell** (`home/header.dart`, new) hold at the top while the list scrolls. The search opens its tab. The bell shows how many notifications are newer than the last look, kept on the device for each account: the server has no read state. A guest has no bell. «الإشعارات» with none has its fox (`no-notifications`).
3. **One message at a time** (`home/notices.dart`, new; owner, 2026-12-27), the strongest that holds, in the order of CU §6.2: emergency stop, account state, outside the platform's hours, terms, no internet. The next one shows when the first ends.
   - The hours come from `GET platform` with the point, which answers them already and the app ignores; they are read again at the next opening or closing.
   - The review stop and the two other blocks were not drawn: the same strip with the texts of §5.5 and its call and WhatsApp.
   - This closes the backlog's line on §6.2 (the hours, and the account before the stop). `minVersion` and the return time of the maintenance screen stay there.
4. **The banners** (`browsing/banner_strip.dart`): the panel's pictures (1200×500) at the drawing's size, turning every 4.5 seconds, stopped by a touch and for 8 seconds after it, still with reduced motion or a screen reader. A picture that does not load leaves its title on a tint. A category's banner chooses that category on the home.
5. **Loading, failure and pulling:** the drawing's blocks with the loader over the first; «تعذّر تحميل المطاعم» with the place kept; the pull with the filling mark above the scene.

### Part 2: the restaurants

1. **The categories** (`browsing/category_row.dart`, new): «الكل» stays in sight at the start of the row; the ring moves with the drawing's springs; a press plays the food's movement. A press filters the home in place: the sections give way to that category's restaurants under a title with their number, and the row holds under the search. The phone's back, or «الرئيسية», returns to «الكل». The category's separate page goes.
2. **The sections**, in the panel's order: a title, a line under it, and «عرض الكل» when there is more. Cards are «القطعة الواحدة» (`browsing/restaurant_card.dart`, new): cover, logo, heart, the estimate on the cover, name, categories, rating or «جديد», the fee or «توصيل مجاني», and the state's badge.
3. **«كل المطاعم»** (`browsing/all_restaurants.dart`, new): every restaurant once, as rows, with its number and three filters: «مفتوح الآن», «توصيل مجاني», «عروض». They work together, on the phone, over the answer already read. «عروض» shows only when the answer has that section. Nothing left: the fox (`no-results`) with «إزالة التصفية».
4. **The order inside a list stays the server's** (CU §8.2): filtering never reorders. Closed restaurants stay last and faded, with their opening time.
5. **The heart** fills at once; a failure returns it and says so beside it. A guest goes to the sign-in, as today.
6. **Opening from what was pressed** (`home/opening.dart`, new): the restaurant's screen grows out of its card and returns into it, by the page of the drawing's `open()`. The phone's back in the middle of it turns it round. With reduced motion, a fade.
7. **`RestaurantTile` stays** for the search, the favourites and a banner's list until their screens are drawn.
8. **Spec, in the same pull request:** CU §2 a decision for each change; §6.2 (one at a time), §8.1 (filtering in place, the sections' lines, «عرض الكل», «كل المطاعم» and its filters, the bell), §8.2 (the category's page), §9.6, §13, Appendix B; CU-7, CU-26 and CU-27 in the checklist; the backlog's line; `docs/code`.

**Where the approved drawing gives way to the spec or to the facts.** Show these to the owner on the screen:

| In the drawing                          | Built                                                                                           |
| --------------------------------------- | ----------------------------------------------------------------------------------------------- |
| «ما طلبه أهل اعزاز هذا الأسبوع»         | «الأكثر طلباً هذا الشهر»: the server counts 30 days, and the city's name is not fixed in the app |
| «مفتوح الآن» keeps a «مشغول» restaurant | Only open ones: a busy restaurant takes no orders (CU §9.2)                                     |
| Banners drawn as text on a tint         | The panel's pictures; text on a tint only when the picture is missing                           |

Files (hand-written, 43; generated files, goldens and documents apart):

- `packages/core_ui` (9): `lib/src/chip.dart`, `lib/src/strip.dart`, `lib/src/skeleton.dart` (three new), `lib/core_ui.dart`; `test/chip_test.dart`, `test/strip_test.dart`, `test/skeleton_test.dart` (new); `widgetbook/lib/lists.dart` (new), `widgetbook/lib/main.dart`.
- `apps/customer/lib/src` (20): `home_screen.dart`, `home/header.dart`, `home/notices.dart`, `home/opening.dart` (three new), `browsing/banner_strip.dart`, `browsing/category_row.dart`, `browsing/restaurant_card.dart`, `browsing/all_restaurants.dart` (three new), `browsing/home_sections.dart`, `browsing/browsing.dart`, `browsing/categories.dart`, `browsing/category_screen.dart` (deleted), `browsing/restaurant_list.dart`, `browsing/heart_button.dart`, `router.dart`, `account/account_banners.dart`, `emergency_stop.dart`, `platform.dart`, `notifications/notifications.dart`, `notifications/notifications_screen.dart`.
- Strings and checks (2): `app_ar.arb`; `scripts/raw-values.mjs` lists the designed files of `browsing`, whose other screens are not designed yet.
- `apps/customer/test` (12): `home_notices_test.dart`, `category_row_test.dart`, `all_restaurants_test.dart`, `opening_test.dart` (four new), `home_layout_test.dart`, `browsing_test.dart`, `banners_test.dart`, `favourites_test.dart`, `notifications_test.dart`, `offline_browsing_test.dart`, `account_state_test.dart`, `platform_test.dart`.

Tests written first:

- **CU-7:** the panel's order; a section without restaurants is absent; closed last and faded with the opening time, in a section, a category and a filtered list; «عرض الكل».
- **Messages:** every pair shows the stronger one; it gives way when it ends; the hours change by the server's time with a wrong phone clock; the stop shows to a blocked customer.
- **Filters:** each alone and together; a busy and a paused restaurant are not «مفتوح الآن»; «عروض» absent without its section; the empty result and its way out; the number is always the number of rows.
- **Categories:** the filter and the way back; a category without a restaurant; one without a drawing shows its picture; quick presses end on the last one.
- **Banners:** each of the four targets; turning, holding under a finger, still with reduced motion; a missing picture.
- **Bell:** the count, zero after looking, another account's count is its own, no bell for a guest.
- **Heart:** a failure returns it. **Offline:** the kept home with its message; **failure** with the place kept.
- **Opening:** a press while it opens does nothing twice; back in the middle; the card scrolled away or gone on return.
- **Layout:** no overflow at 360×640 and at 130% text; long Arabic names; 48 targets; the drawing's motion at 0, 35, 70 and 100%.

Checkpoints: header and scenery; messages; banners; loading and failure; categories; cards and sections; all the restaurants; the heart; the opening; spec and evidence.

## Stopped at

Built, on top of `main` (merge `705e60af`), seen on the emulator, its faults fixed, 2026-12-28. Left: the owner's look and what follows it, under «Left for the computer». D.18e is stacked on this branch (`feat/home-orders`).

## Evidence

- `node scripts/verify.mjs --changed` in the cloud: hooks and scripts, design values, format, Dart analysis and every Flutter test of the eight packages passed. Its web step needs Chromium, which that machine does not have: CI runs it.
- Tests first for the parts of `core_ui`; the screen's own were partly written with their code, not before as the plan asks. New: `home_notices_test.dart` (every pair of messages, the stronger first, then the weaker when it ends), `category_row_test.dart`, `all_restaurants_test.dart`, `opening_test.dart`, `home_refresh_test.dart` and `home_full_layout_test.dart` (13 states with long names at 390×844 and 360×640, at 100% and 130%: nothing overflows, every target is 48).
- `reviewer` (medium, two rounds): one blocking finding (another place's restaurants stayed under the new place's name), nine to fix, seven minor; then one blocking and one minor in the first one's fix. All fixed, each with a test.
- `critic` (two rounds) on the home drawn by the app's widgets in 20 states, by day and by night at 390×844 and at 360×640 with 130% text, beside the approved drawing: six findings, all fixed; none in the second round. The pictures used another typeface: the next line is the real app.
- **The emulator** (2026-12-28, Android 16, debug build, the local server with its answers set for each state): 20 states by day, by night and at 360×640 with 130% text, and eight movements recorded. Three faults, each fixed with a test: the categories' row pushed the page down when its read answered; the scenery and the place's pill stayed away after a short category was left; a card stayed blank for a moment after its restaurant's page went back into it. The night and most of the short phone's pictures are from the build before these fixes, which change no still picture.
- `critic` on those renders beside the approved drawing: one blocking finding, a card 2 px too low for its text at 130% (Android's text grows on a curve, which the tests' linear scale hid), fixed with Android's own table in `home_full_layout_test.dart`; «إزالة التصفية» touched the bar on the short phone, fixed. Not changed: at 360×640 with 130% the first restaurant's name needs a scroll; the closed row and the words of a server's failure are as approved, and wait for the owner in the backlog.
- `reviewer` (medium), third round on the merge, fourth and fifth on the fixes: no blocking finding; three stale documents, fixed.
- `node scripts/verify.mjs --changed` on the final tree, on the computer, its web step too: passed (2026-12-28).
- Not seen: a real phone, a release build's smoothness, a guest's home, «9+» on the bell, the fox of the morning, noon and evening, and TalkBack.

## Before deploying

The server of D.18a first. New staging APKs of the customer app.

## To check on staging

On a phone: the home by day and by night; choose a category and go back; each filter; a heart in airplane mode; open a restaurant and return; pull to refresh; start and end an emergency stop from the panel.

## Left for the computer

In this order:

1. **The server of D.18a** on staging, before any app built from here.
2. **The owner on their phone** («To check on staging»), and their word on what was not drawn (below) and on the table «Where the approved drawing gives way». Then the roadmap, `gh pr ready` and auto-merge.
3. **New staging APKs** of the customer app.

## Notes for the next session

- **Not drawn, decided here; show them to the owner:**
  - «انضمت إلينا هذا الشهر» and «مطاعم عليها كود خصم الآن» under their sections; a custom section has no line
  - «عرض الكل» shows from the third restaurant
  - the fox changes at 5, 11, 16 and 19
  - the review stop and the two other blocks are in the same strip, with the call and WhatsApp under the text; the sad fox of the sign-in stands over them
  - the hours name the day only when the opening is a day away or more
  - the bell says «9+» over nine
  - a banner's picture is whole, 322×134, and 240×100 on a short phone
  - a restaurant without a picture shows its first category's food on that category's colour, else the fox mark
  - «عرض الكل», the bell and a banner grow into their page as a restaurant does
  - an error of the server over a list already read shows the question «تعذّر تحميل المطاعم» in its place, as D.18c decided; this slice kept the list under a note before the merge. No answer at all keeps the list, with its message
  - an action that would squeeze the message's text goes under it
- **The logo that travels into the restaurant's page** in the drawing waits for that page's design.
- **More files than the plan** (its 43): the home's movements are in `home/stage.dart`, `pull.dart`, `glide.dart` and `spring.dart`; a section and its page in `browsing/home_section.dart`; `rail.dart`, `trade.dart` and `refresh.dart` beside them; `account_banners.dart` became `office_sheet.dart`.
- `scripts/raw-values.mjs` takes single files now, for the designed ones of `browsing/`.
- After D.18a (the category's drawing) and D.18c (the tabs and the place).
- With an order running, the banners move under the first section: that comes with the order's card, in D.18e.
- Out of scope: the design of the search, the favourites, a banner's list, the restaurant's screen and the notifications' list.
