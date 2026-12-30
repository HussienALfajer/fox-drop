# Smoothness of the customer app

A study of every screen of `apps/customer`, made on 2026-12-28 on the code of D.18e. It records each movement that hitches, its cause, the fix that was tried and the numbers on both sides. The study itself changed no app code. **The owner approved every fix, rule and check on 2026-12-28, except problem 7, which stays as it is until they choose.** What is fixed, with its new numbers, is in "After the fixes"; the rest of this page is the app as it was studied.

## After the fixes

The code has the fixes of all the problems but 7: 1 to 3 from [#537](https://github.com/HussienALfajer/fox-drop/pull/537), the others from the pull request after it. The same flows on the same phone, three rounds, on a build with all of them. The worst is the longer of the worst build and the worst raster.

| #   | Movement                       | Late before → after | Worst before → after (ms) |
| --- | ------------------------------ | ------------------- | ------------------------- |
| 1   | Restaurant opens               | 15% → 18%           | 24.9 → 18.2               |
| 1   | Restaurant closes              | 43% → 16%           | 28.4 → 20.8               |
| 1   | Cart opens                     | 11% → 4%            | 17.7 → 14.5               |
| 1   | Cart closes                    | 25% → 11%           | 21.9 → 25.1               |
| 1   | Order opens                    | 11% → 14%           | 29.0 → 20.1               |
| 1   | Order closes                   | 18% → 13%           | 33.7 → 21.0               |
| 1   | «عرض الكل» opens               | 16% → 9%            | 17.8 → 21.2               |
| 1   | «عرض الكل» closes              | 16% → 8%            | 19.8 → 13.6               |
| 1   | The place's panel opens        | 13% → 1%            | 13.3 → 9.8                |
| 2   | Keyboard leaves the restaurant | 18% → 0%            | 16.7 → 7.6                |
| 2   | Keyboard leaves the search     | 26% → 6%            | 17.7 → 10.9               |
| 2   | Keyboard leaves the suggestion | 7% → 2%             | 15.7 → 10.1               |
| 3   | Sign-in: number to code        | 8% → 2%             | 30.5 → 14.5               |
| 4   | A category is chosen           | 6% → 2%, back 4%    | raster p99 10.7 → 8.2     |
| 5   | The birthday sheet opens       | 8% → 1%             |                           |
| 5   | The birthday sheet closes      | 8% → 0%             |                           |
| 5   | A birthday wheel turns         | 2% → 0%             |                           |

- **8, the courier fox:** 126 → 60 frames a second at rest.
- **9, graphics memory of the home:** 228 → 206 MB, and with a running order about 310 → 247 to 272 MB (two starts). The study's own experiment gave 230.
- **6, texts laid out while the dock moves:** the layouts are gone (a test holds it); the weak setting was not measured again.

**Problem 1 is better, not solved.** Openings from a card stay over the target: their late share did not fall (two runs differ by about 5 points), only their worst raster did, from 25–29 to 14 ms (the table shows the build where it is the longer). Closings fell by a quarter to two thirds and are still over 3%. Two worst frames got longer: the cart's closing and the opening of «عرض الكل». About half of what is left is the page being drawn at a new scale on each frame. The one long build as a page comes or goes is shorter, not gone. The next section is what was found and changed since.

## How it was measured

- A Galaxy A56 (120 Hz, so 8.33 ms for each frame), a profile build on Flutter 3.47.9, dark theme. The data was served locally and made long on purpose: a menu of 60 items, 24 orders, 24 notifications.
- Presses, swipes and Back were sent by a script, always in the same places, three rounds of each flow, each from a fresh start. The engine's own frame times were read. Learning where things are and measuring never share a start, because reading the screen costs frames.
- **Late:** the build (the whole UI thread) or the raster of a frame took over 8.33 ms. **Weak:** the app's threads were pinned to the four slow cores. The GPU stays the A56's, so it is not a real cheap phone.
- **Results:** _smooth_ is at most 3% late and nothing over 16.7 ms; _one slow frame_ is at most 3% late with a frame over 16.7 ms; _hitches_ is over 3% late. A short movement has 50 to 70 frames for each three rounds, so 4% or 5% there is two or three frames.
- **A cause is proven** only when it was removed or changed in a local build and the same movement was measured again. The rest is under "Suspected, not proven".
- Repeats of the same build differ by about 5 points on a page's opening and closing. A smaller difference than that is not a result.

## The start of the app (D.21)

`measure.mjs opening` starts the app paused, listens to its frames and lets it go, so the first ones are counted too. On 2026-12-29: 1.9% late of 1118 frames in three openings, worst 47.6 ms. All but one of the late frames are in the first 0.5 s, where the home is built: the opening scene keeps its logo still until then, for at most 0.45 s once the phone has said what started the app.

## The cart's movements (D.20c)

Measured on 2026-12-30 on the same phone, by night, three rounds (flows `cart` and `cartwaits`); the whole table is in the [slice file](../slices/D.20c-cart-movements.md).

- **Inside the cart** every change is within the target or on its edge: 0 frames over 16.7 ms and 1.2 to 3.1% late for one more, one less, removing and «راجع»; «تراجع» has one frame of 17.1 ms.
- **From the restaurant's bar** the page stands still and only its frame opens (`_Opening` in `home/opening.dart`): 8% late, from its first build, and a raster of at most 9.7 ms. Back: 1.3%.
- **From the home's button** the page grows (`_Growing`): 40% late, with a raster of 7 to 9 ms on nearly every frame, just over or under the 8.3 of one. Back: 8%. This is problem 1 below, still open.

## Checkout's movements (D.22d)

Measured on 2026-12-30 on the same phone, by night, three rounds (flows `checkout`, `checkoutform` and `sent`); the whole table is in the [slice file](../slices/D.22d-checkout-movements.md).

- **Inside checkout** the code, a currency, the form and what is missing are 0.4 to 2.1% late, with single frames of 17.2 and 20.8 ms. An order that is sent, with the receipt on its way to the fox, is 1.7% late and has no frame over 12 ms.
- **From the cart's button** the page stands still and only its frame opens: 20 to 22% late, from its first build of 11 to 22 ms and the frames that wait behind it. Back: 5 to 7%. It is the item below.
- The map was not on the page: this build has no map style.

## Pages that open from a card (2026-12-30)

What was left of problem 1, on the same phone, by night, profile builds that differ in one thing each. Late share, and the worst raster in ms:

| Movement                        | Before            | After             | What did it                   |
| ------------------------------- | ----------------- | ----------------- | ----------------------------- |
| Cart closes to the home         | 7–8%, 11.6–15.2   | 2–5%, 10.1–16.6   | drawn at its own size         |
| Restaurant closes               | 13%, 21.4         | 1–4%, 11.8–13.5   | one picture                   |
| Cart opens from its wide button | 27–29%, 11.1–13.2 | 4–11%, 11.0–11.4  | drawn at its own size         |
| Restaurant opens                | 21%, 13.5         | 22–25%, 13.6–13.9 | nothing: it looks as approved |

The cart's opening was measured four times after the fix: 4, 6, 11 and 36%. The 36% was the first flow after the phone was unlocked; the same build did not repeat it, and the old build between two of the others gave 27%. The changes inside the cart stayed at 2 to 3%, and `cart/open` at 6% (8% before) with one build of 31.7 ms. One restaurant closing of the two runs is at 3.6%, over the target.

**The causes, each proven by a build without it:**

- **A page that changes size has all its letters drawn anew in every frame.** Impeller keeps its letters for one scale. In the trace its atlas of letters was made again in 58 of the 69 frames of the cart's opening, for up to 5.9 ms. With the page at its own size the median raster falls from 7.5 to 4.7 ms. So the cart's page does not grow out of its wide button (`OpenFrom.wide`, the owner's choice: it looks almost the same), and a page that gets smaller is one still picture (`LeavesStill`).
- **Every card of the home was built in the frame in which a page came or went,** 8 to 12 ms: `OpenFrom` and `ItemFrom` asked for `TickerMode` in the card's own context, and the banners did too. `BackInFront` asks alone now. The longest build of a closing went from 17–23 to 11–17 ms.

**The restaurant's page still opens late.** At its own size it would be at 6%, but out of a narrow card its sides are cut until the frame is wide; the owner kept it growing (2026-12-30).

**What the late share does not say:**

- In the middle of an opening the raster thread works 3 to 5 ms of its 8 and waits for its turn on the screen for the rest, since the first frames filled the queue. Many frames are thus counted a little over 8.33 ms that the eye never misses. The refreshes really lost, from the gaps between frames, are 5 to 12 of about 115 in an opening (27 in one, in the run of 36%), and 3 to 10 of about 80 in a closing. The fixes hardly changed them on this phone: what they take away is half of the raster's work, which a weaker phone should feel; that was not measured.
- Taking a picture of a page costs about 19 ms on the raster thread that Flutter counts in no frame: the two or three refreshes lost at the start of a closing.

## Problems with a proven cause

Late share before → after, and the worst raster or build in ms where that is what changed. Line numbers are those of the commit studied.

| #   | Movement                                     | Before → after                                                                                                                                                                                                    | Cause                                                                                                                                                                                                                                                                                                                           | Fix tried                                                                                                                                                                    |
| --- | -------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | A page opens or closes from what was pressed | Restaurant closes 43–48% → 15%; it opens at 15–17% either way, but its worst raster falls from 25–34 to 16 ms. Cart 11% → 6%, back 25% → 9%. Order 11% → 8%, back 18% → 7%. «عرض الكل» 16% → 13%, back 16% → 10%. | `home/opening.dart:306,323`: the whole page, and the copy of what was pressed, are inside an `Opacity`, so each frame draws them into a layer of the size of the screen first                                                                                                                                                   | The page is painted solid and its ground's colour fades away over it; the pressed copy is a still picture                                                                    |
| 2   | The keyboard moves over any screen           | Restaurant 17–18% → 0% (build p99 17 → 4 ms); search 26–30% → 6%; suggestion 7–13% → 2%, and its opening 10–14% → 6%                                                                                              | The home stays alive under every screen and is built again on each frame of the keyboard, because it listens to the whole `MediaQuery` (`home_screen.dart:64`, and through it `opening.dart:101`, `place_panel.dart:62`). The experiment froze the measures for the whole covered shell, so the share of each line is not known | What is covered keeps the measures of when it was last seen                                                                                                                  |
| 3   | Sign-in: the number goes, the code comes     | 8% → 1–2%, worst raster 18–31 → 10–11 ms                                                                                                                                                                          | `scenery/scenery_card.dart:48`: two `FadeTransition`s over the full card                                                                                                                                                                                                                                                        | A still picture of each side fades                                                                                                                                           |
| 4   | A category is chosen                         | 6% → 2%, raster p99 10.7 → 7.7 ms                                                                                                                                                                                 | `browsing/trade.dart:81`: `SliverOpacity` over the long list                                                                                                                                                                                                                                                                    | The ground's colour over the sliver                                                                                                                                          |
| 5   | The birthday sheet                           | Opens 8% → 2%, closes 8% → 1%, its wheel 2% → 0% (weak: 21% → 5%, 24% → 4%)                                                                                                                                       | `profile/birthday_sheet.dart:296`: a `ShaderMask` on each of the three wheels                                                                                                                                                                                                                                                   | A gradient of the sheet's colour over the wheel                                                                                                                              |
| 6   | Scrolling the home with a running order      | Weak: 21% → 14%, refreshes lost 147 → 57. A56: 1%, no change                                                                                                                                                      | `home/parts.dart:67`, `home/rolling_digits.dart:24`: texts are measured again on each frame while the dock moves                                                                                                                                                                                                                | The measured sizes are kept                                                                                                                                                  |
| 7   | The end of every list                        | One frame of 21–30 ms at each end. Restaurant: worst raster 28 → 4 ms (scroll), 26 → 6 ms (fling)                                                                                                                 | Android's stretch of the list, which draws the whole list through a layer                                                                                                                                                                                                                                                       | No stretch. **This changes what a finger feels at the end of a list, so it is the owner's choice.** Tried on the restaurant only; the other lists show the same single frame |
| 8   | The home at rest with a running order        | 126 frames a second for ever. At 60 the drawing work falls by about a third, at 30 by more than half                                                                                                              | `fox/order_fox.dart:183`: the courier fox's loop asks for every refresh                                                                                                                                                                                                                                                         | A timer of 60 a second (30 is visible to a careful eye)                                                                                                                      |
| 9   | Graphics memory of the home                  | 313 → 230 MB                                                                                                                                                                                                      | `fox/fox.dart:406`: every layer of the fox is drawn at 340 dp whatever size it shows                                                                                                                                                                                                                                            | Drawn at the size shown                                                                                                                                                      |

Problem 1 is not solved whole. With a flat colour in place of the restaurant's page, opening falls from 17% to 8%, so about half of what is left is the page itself being drawn at a new scale on each frame. The restaurant's opening will not reach 3% with the fix above.

On the weak setting the fixes of 1 and 2 together, with a still picture of the page underneath, gave: restaurant opens 82% → 49%, closes 69% → 29%; cart opens 33% → 26%; search's keyboard 41% → 15%. The still picture also made the longest build longer (42 → 67 ms).

## Suspected, not proven

- **The first build of a page is one long frame:** 12–33 ms on the A56 and up to 55 ms on the weak setting (checkout 33, price report 33, address form 26, cart's line 31, a tab's first visit 17–30). The timeline shows the whole page built and laid out in that frame. No experiment removed it: preloading the tabs and keeping the unfiltered home alive did not help. Undesigned pages use `ListView(children: […])`, which makes every child's widget at once; the designed ones will not.
- **The place's panel** opens at 10–13% late, and 6% with the fix of problem 1 (`home/place_panel.dart:213,234,255`). The difference is near what two runs differ by.
- **The menu of the price report** closes at 12% late with a raster of 21 ms. It is Material's own menu, on a page to be redrawn.
- **Typing in the search and in the menu** has 27% and more late, of 9 to 33 frames in all: too few to judge.

## Tried, and no gain

- The page's rounded clip taken off during the opening; the pressed copy left out; `OpenFrom` not told to build again. Late share the same.
- A still picture of the page underneath: closing 15% → 10%, but a build of 25–30 ms at the start of the movement. Not worth it on its own.
- Other page transitions for the plain pages (a slide without a fade, and Material's zoom): the same 2–6%. Android's default stays.
- Closed cards without `ColorFiltered`; a `RepaintBoundary` around the courier fox and the road; tabs loaded ahead; the next fox scenes drawn ahead.
- The foxes as live vector drawings: raster 4 → 32 ms. The raster drawing of today must stay.

- For a page that opens (2026-12-30): without the logo's and the fox's travel, 21 → 20% and 28 → 24%, within what two runs differ by; the page as a picture taken again as it changes, fewer late frames but 14 to 53 refreshes lost; the page scaled through a filter layer, 59 to 81% late; its size changed in steps, no change.

## Good already, keep it

Start in 0.62 s. The home scrolls at 0% and flings at 1%; so do the restaurant with 60 items, the search, the orders and every list of the account but for the frame at the end. Nav bar, heart, counter, options, ticks, rating stars, the map under a finger, dialogs opening, and an order that arrives, changes or goes: 0–3%.

## Target

On the A56: at most 3% late in any movement and no frame over 16.7 ms after a page's first. The opening of a full page from a card is the exception until the rest of problem 1 has a fix: no frame over 16.7 ms, and its share written down. For cheap phones there is no number until one is measured.

## Rules

They are in force: `apps/customer/CLAUDE.md`, "Smooth movements". Each comes from a problem above: 1 from problems 1, 3, 4 and 5; 2 from 2; 3 from 6; 4 from 8; 5 from 9.

**The item's page (D.19b) and the restaurant's page (D.19c, D.19d) need rules 1, 2 and 6.** The photo that travels and the fade back of D.19b are rule 1. The note over the keyboard and the menu's search are rule 2. Both pages open through `opening.dart` over the home, whose fix is problems 1 and 2.

## Checks

- **`scripts/smoothness.mjs`**, run by `verify.mjs`, refuses `MediaQuery.of(` and the five widgets of rule 1 in the customer app and `core_ui`, unless a `// smooth: <why>` is right above. It reads text and cannot see a size: the reason is for the reviewer.
- **Widget tests** (`apps/customer/test/`): the keyboard over a covered home builds nothing of it, a page is never drawn half seen through, is a picture only on its way out, and builds no other card (`opening_test.dart`, `item_route_test.dart`, `banners_test.dart`), what is still is not drawn again (`still_picture_test.dart`), an endless movement draws at most 60 times a second (`loop_test.dart`), a text is laid out once (`text_size_test.dart`), a drawing is made at the size shown (`drawn_at_test.dart`).
- **The measuring tool**, `scripts/smoothness/measure.mjs`: runs flows on a phone, with its own answers, and prints the table. A new screen adds a flow of a few lines to `flows.mjs`.
- **A step in `/build-slice` §4**, through `.claude/skills/verify/references/phone-screens.md`: run the slice's flow, put the table in the slice file, and explain anything over the target.

## What was not covered

- No cheap phone, no iPhone, no light theme.
- 208 of the 467 lines of the inventory were not measured; the reason is beside each. Most are actions that really send, buttons that leave the app, permissions, and failed states that were not staged.
- Presses came from a script. Keyboards and sheets closed by a key may run at 60 Hz where a finger gets 120.
- The new look of fix 1 was compared with the old in recordings of the restaurant only: the same path and shape, a slightly different cross-over. The others were not compared.
- One run emptied the test cart, so its cart rows were thrown away and measured again.

## Every movement measured

The build as it is, three rounds each. Names are `flow/step` of `flows.mjs`. The first pass, on the designed screens, used other tools; its results are in the checklist as "first pass".

| Step                        | Frames | Build p99 / max (ms) | Raster p99 / max (ms) | Late | Result                  |
| --------------------------- | ------ | -------------------- | --------------------- | ---- | ----------------------- |
| `restaurant/open`           | 224    | 13.8 / 16.2          | 24.4 / 24.9           | 15%  | **hitches**             |
| `restaurant/scroll`         | 1052   | 2.6 / 4.0            | 5.1 / 25.4            | 0%   | one slow frame          |
| `restaurant/fling`          | 1107   | 3.4 / 7.0            | 6.0 / 22.5            | 0%   | one slow frame          |
| `restaurant/hours`          | 225    | 6.8 / 6.9            | 3.7 / 4.9             | 0%   | smooth                  |
| `restaurant/hours-back`     | 66     | 5.4 / 5.4            | 8.1 / 8.1             | 0%   | smooth                  |
| `restaurant/prices`         | 222    | 7.3 / 8.4            | 13.3 / 15.6           | 2%   | smooth                  |
| `restaurant/prices-ok`      | 59     | 6.5 / 6.5            | 12.1 / 12.1           | 5%   | **hitches**             |
| `restaurant/heart`          | 228    | 4.8 / 6.0            | 4.8 / 6.3             | 0%   | smooth                  |
| `restaurant/find`           | 156    | 10.6 / 13.5          | 11.1 / 12.2           | 3%   | smooth                  |
| `restaurant/type`           | 9      | 4.7 / 4.7            | 9.7 / 9.7             | 56%  | too few frames to judge |
| `restaurant/untype`         | 48     | 5.3 / 5.3            | 8.8 / 8.8             | 2%   | smooth                  |
| `restaurant/keys-away`      | 60     | 16.7 / 16.7          | 10.0 / 10.0           | 18%  | **hitches**             |
| `restaurant/close`          | 185    | 13.7 / 21.3          | 26.3 / 28.4           | 43%  | **hitches**             |
| `item/open`                 | 222    | 10.9 / 18.7          | 5.0 / 5.0             | 1%   | one slow frame          |
| `item/size`                 | 226    | 3.7 / 10.1           | 5.3 / 7.7             | 1%   | smooth                  |
| `item/extra`                | 227    | 4.1 / 6.8            | 7.2 / 9.4             | 1%   | smooth                  |
| `item/scroll`               | 407    | 2.6 / 3.4            | 9.4 / 26.7            | 2%   | one slow frame          |
| `item/close`                | 68     | 7.0 / 7.0            | 7.8 / 7.8             | 0%   | smooth                  |
| `item/open-again`           | 224    | 14.2 / 14.5          | 4.8 / 5.3             | 1%   | smooth                  |
| `item/drag-away`            | 232    | 1.1 / 1.2            | 20.0 / 21.9           | 1%   | one slow frame          |
| `cart/open`                 | 314    | 12.2 / 17.5          | 13.9 / 17.7           | 11%  | **hitches**             |
| `cart/continue`             | 148    | 27.2 / 28.7          | 9.1 / 9.4             | 5%   | **hitches**             |
| `cart/scroll`               | 951    | 1.9 / 4.8            | 5.7 / 23.8            | 0%   | one slow frame          |
| `cart/close`                | 156    | 5.5 / 7.7            | 7.3 / 7.5             | 0%   | smooth                  |
| `cart/close-cart`           | 231    | 16.2 / 21.9          | 15.6 / 17.0           | 25%  | **hitches**             |
| `search/tab`                | 232    | 16.8 / 20.3          | 8.3 / 13.1            | 3%   | one slow frame          |
| `search/type`               | 33     | 23.5 / 23.5          | 12.2 / 12.2           | 27%  | too few frames to judge |
| `search/keys-away`          | 58     | 17.7 / 17.7          | 12.2 / 12.2           | 26%  | **hitches**             |
| `search/scroll`             | 972    | 2.7 / 9.1            | 9.1 / 30.3            | 1%   | one slow frame          |
| `search/fling`              | 698    | 2.0 / 2.6            | 8.7 / 20.6            | 1%   | one slow frame          |
| `search/items`              | 226    | 14.1 / 15.1          | 10.0 / 11.5           | 2%   | smooth                  |
| `search/restaurants`        | 228    | 8.4 / 20.1           | 6.4 / 9.4             | 2%   | one slow frame          |
| `search/swipe-tab`          | 321    | 3.8 / 18.2           | 5.6 / 6.8             | 1%   | one slow frame          |
| `search/open`               | 16     | 10.6 / 10.6          | 6.5 / 6.5             | 31%  | too few frames to judge |
| `search/close`              | 140    | 10.5 / 10.8          | 8.9 / 13.4            | 5%   | **hitches**             |
| `orders/tab`                | 226    | 18.1 / 18.2          | 8.2 / 12.1            | 3%   | one slow frame          |
| `orders/scroll`             | 996    | 3.4 / 7.5            | 6.8 / 21.7            | 0%   | one slow frame          |
| `orders/fling`              | 845    | 3.1 / 5.0            | 7.5 / 21.5            | 1%   | one slow frame          |
| `orders/pull`               | 258    | 4.1 / 4.2            | 17.9 / 20.9           | 1%   | one slow frame          |
| `orders/open`               | 13     | 19.3 / 19.3          | 8.1 / 8.1             | 31%  | too few frames to judge |
| `orders/rate-away`          | 6      | 5.0 / 5.0            | 11.6 / 11.6           | 33%  | too few frames to judge |
| `orders/scroll-order`       | 981    | 3.1 / 5.7            | 6.7 / 23.3            | 0%   | one slow frame          |
| `orders/close`              | 198    | 25.3 / 25.5          | 7.7 / 8.7             | 2%   | one slow frame          |
| `account/tab`               | 237    | 23.0 / 27.3          | 6.3 / 12.5            | 2%   | one slow frame          |
| `account/scroll`            | 1050   | 2.3 / 6.6            | 13.2 / 20.4           | 1%   | one slow frame          |
| `account/profile`           | 158    | 11.8 / 12.2          | 9.6 / 9.8             | 3%   | smooth                  |
| `account/profile-back`      | 154    | 3.5 / 4.2            | 10.5 / 10.6           | 2%   | smooth                  |
| `account/addresses`         | 157    | 14.6 / 17.3          | 9.3 / 10.0            | 4%   | **hitches**             |
| `account/addresses-scroll`  | 1060   | 1.5 / 2.5            | 6.0 / 24.0            | 1%   | one slow frame          |
| `account/addresses-back`    | 156    | 2.9 / 3.3            | 3.6 / 4.4             | 0%   | smooth                  |
| `account/favourites`        | 157    | 19.9 / 20.3          | 9.7 / 11.5            | 6%   | **hitches**             |
| `account/favourites-scroll` | 1022   | 2.3 / 7.4            | 6.5 / 22.7            | 1%   | one slow frame          |
| `account/favourites-back`   | 158    | 2.6 / 3.0            | 5.6 / 10.6            | 1%   | smooth                  |
| `account/codes`             | 156    | 14.0 / 15.9          | 10.3 / 11.4           | 5%   | **hitches**             |
| `account/codes-scroll`      | 1004   | 2.4 / 3.6            | 5.3 / 24.8            | 0%   | one slow frame          |
| `account/codes-ended`       | 225    | 10.7 / 12.8          | 4.2 / 5.3             | 1%   | smooth                  |
| `account/codes-back`        | 156    | 3.5 / 4.2            | 7.8 / 8.7             | 1%   | smooth                  |
| `account/bell`              | 9      | 24.4 / 24.4          | 6.4 / 6.4             | 33%  | too few frames to judge |
| `account/bell-scroll`       | 1002   | 2.6 / 4.1            | 5.8 / 22.9            | 0%   | one slow frame          |
| `account/bell-back`         | 6      | 3.3 / 3.3            | 6.1 / 6.1             | 0%   | too few frames to judge |
| `address/edit`              | 148    | 26.3 / 26.4          | 10.4 / 10.4           | 4%   | **hitches**             |
| `address/label`             | 226    | 5.4 / 7.2            | 4.7 / 5.6             | 0%   | smooth                  |
| `address/scroll`            | 1004   | 1.2 / 2.2            | 5.4 / 27.4            | 0%   | one slow frame          |
| `address/back`              | 156    | 2.7 / 2.9            | 3.8 / 7.3             | 0%   | smooth                  |
| `address/remove`            | 225    | 3.0 / 11.2           | 7.8 / 15.5            | 2%   | smooth                  |
| `address/remove-no`         | 60     | 3.6 / 3.6            | 11.5 / 11.5           | 5%   | **hitches**             |
| `active/open`               | 311    | 17.1 / 24.0          | 22.8 / 29.0           | 11%  | **hitches**             |
| `active/scroll`             | 957    | 2.2 / 6.7            | 6.8 / 21.6            | 1%   | one slow frame          |
| `active/pull`               | 268    | 3.8 / 5.0            | 14.9 / 20.1           | 1%   | one slow frame          |
| `active/help`               | 222    | 6.2 / 9.6            | 5.2 / 6.9             | 1%   | smooth                  |
| `active/cancel`             | 94     | 9.4 / 9.4            | 10.4 / 10.4           | 6%   | **hitches**             |
| `active/reason`             | 227    | 3.4 / 4.8            | 5.8 / 9.9             | 0%   | smooth                  |
| `active/reason-note`        | 218    | 3.5 / 11.6           | 5.6 / 9.3             | 1%   | smooth                  |
| `active/cancel-away`        | 69     | 5.5 / 5.5            | 9.3 / 9.3             | 4%   | **hitches**             |
| `active/close`              | 396    | 6.4 / 33.7           | 22.1 / 24.7           | 18%  | **hitches**             |
| `ride/open`                 | 249    | 21.1 / 24.9          | 29.5 / 30.1           | 18%  | **hitches**             |
| `ride/map-move`             | 234    | 0.5 / 1.0            | 3.5 / 6.1             | 0%   | smooth                  |
| `ride/scroll`               | 480    | 1.7 / 3.2            | 6.1 / 24.5            | 1%   | one slow frame          |
| `ride/close`                | 374    | 6.4 / 27.3           | 25.0 / 27.8           | 22%  | **hitches**             |
| `checkout/open`             | 146    | 27.4 / 33.1          | 8.2 / 9.2             | 5%   | **hitches**             |
| `checkout/scroll`           | 939    | 1.8 / 7.1            | 4.5 / 24.8            | 0%   | one slow frame          |
| `checkout/fling`            | 835    | 2.4 / 7.8            | 7.1 / 21.5            | 1%   | one slow frame          |
| `checkout/address`          | 228    | 2.1 / 2.9            | 4.7 / 7.3             | 0%   | smooth                  |
| `checkout/note`             | 226    | 4.6 / 11.0           | 4.1 / 4.6             | 1%   | smooth                  |
| `checkout/pay`              | 228    | 1.8 / 2.7            | 5.0 / 8.0             | 0%   | smooth                  |
| `checkout/close`            | 153    | 7.8 / 10.6           | 8.7 / 9.5             | 2%   | smooth                  |
| `rate/sheet`                | 220    | 13.2 / 14.3          | 4.2 / 4.9             | 1%   | smooth                  |
| `rate/star`                 | 225    | 11.8 / 12.6          | 6.9 / 9.8             | 1%   | smooth                  |
| `rate/chip`                 | 226    | 3.4 / 9.9            | 7.4 / 8.7             | 1%   | smooth                  |
| `rate/star-low`             | 226    | 4.6 / 10.9           | 7.2 / 9.8             | 1%   | smooth                  |
| `rate/away`                 | 68     | 10.7 / 10.7          | 9.3 / 9.3             | 4%   | **hitches**             |
| `rate/report`               | 157    | 21.4 / 22.7          | 7.3 / 7.4             | 2%   | one slow frame          |
| `rate/type`                 | 227    | 3.4 / 7.8            | 4.2 / 5.7             | 0%   | smooth                  |
| `rate/report-scroll`        | 1014   | 1.3 / 10.9           | 5.0 / 27.4            | 0%   | one slow frame          |
| `rate/report-back`          | 156    | 7.2 / 9.9            | 8.1 / 9.2             | 1%   | smooth                  |
| `suggest/open`              | 147    | 17.4 / 18.0          | 8.3 / 10.2            | 10%  | **hitches**             |
| `suggest/field`             | 157    | 8.1 / 11.0           | 6.4 / 10.2            | 1%   | smooth                  |
| `suggest/keys-away`         | 95     | 15.7 / 15.7          | 9.5 / 9.5             | 7%   | **hitches**             |
| `suggest/back`              | 143    | 8.6 / 11.3           | 10.6 / 10.8           | 3%   | smooth                  |
| `price/open`                | 150    | 33.0 / 33.0          | 5.2 / 5.4             | 2%   | one slow frame          |
| `price/menu`                | 117    | 10.5 / 12.8          | 12.4 / 12.5           | 5%   | **hitches**             |
| `price/menu-scroll`         | 272    | 1.9 / 2.1            | 3.9 / 4.2             | 0%   | smooth                  |
| `price/pick`                | 108    | 7.7 / 9.2            | 21.5 / 21.5           | 12%  | **hitches**             |
| `price/back`                | 151    | 16.7 / 16.8          | 5.1 / 7.9             | 2%   | one slow frame          |
| `pin/form`                  | 155    | 17.2 / 19.8          | 8.7 / 10.4            | 4%   | **hitches**             |
| `pin/open`                  | 112    | 12.4 / 14.7          | 6.1 / 10.3            | 4%   | **hitches**             |
| `pin/move`                  | 442    | 1.7 / 2.8            | 3.4 / 4.6             | 0%   | smooth                  |
| `pin/back`                  | 153    | 5.6 / 5.7            | 7.7 / 8.6             | 1%   | smooth                  |
| `sections/all`              | 242    | 15.9 / 17.8          | 13.9 / 17.1           | 16%  | **hitches**             |
| `sections/scroll`           | 989    | 1.0 / 1.9            | 4.9 / 23.9            | 0%   | one slow frame          |
| `sections/back`             | 229    | 17.7 / 19.8          | 13.8 / 16.0           | 16%  | **hitches**             |
| `two/list`                  | 311    | 14.5 / 25.1          | 25.1 / 32.6           | 11%  | **hitches**             |
| `two/away`                  | 278    | 23.2 / 23.6          | 22.9 / 26.3           | 32%  | **hitches**             |
| `banner/swipe`              | 523    | 2.8 / 3.2            | 6.1 / 7.9             | 0%   | smooth                  |
| `again/press`               | 245    | 5.2 / 8.1            | 7.0 / 13.8            | 1%   | smooth                  |
| `again/keep`                | 118    | 4.5 / 5.3            | 9.0 / 9.8             | 2%   | smooth                  |
| `stop/scroll`               | 1176   | 4.6 / 6.8            | 6.9 / 24.4            | 0%   | one slow frame          |
| `stop/fling`                | 944    | 4.2 / 5.6            | 7.7 / 22.2            | 1%   | one slow frame          |
| `cartedit/edit`             | 212    | 23.4 / 30.7          | 5.3 / 8.5             | 1%   | one slow frame          |
| `cartedit/edit-away`        | 76     | 5.5 / 5.5            | 6.8 / 6.8             | 0%   | smooth                  |
| `tabs/search`               | 244    | 13.3 / 17.1          | 11.5 / 13.8           | 4%   | **hitches**             |
| `tabs/orders`               | 15     | 8.7 / 8.7            | 14.6 / 14.6           | 40%  | too few frames to judge |
| `tabs/account`              | 9      | 1.8 / 1.8            | 14.4 / 14.4           | 44%  | too few frames to judge |
| `tabs/home`                 | 45     | 17.9 / 17.9          | 5.7 / 5.7             | 20%  | **hitches**             |
| `tabs/search-2`             | 3      | 2.1 / 2.1            | 5.8 / 5.8             | 0%   | too few frames to judge |
| `tabs/orders-2`             | 157    | 24.5 / 30.1          | 8.7 / 9.3             | 3%   | one slow frame          |
| `tabs/account-2`            | 163    | 20.2 / 20.8          | 6.4 / 8.1             | 2%   | one slow frame          |
| `tabs/home-2`               | 202    | 26.8 / 29.0          | 9.2 / 10.2            | 5%   | **hitches**             |
| `recent/pick`               | 33     | 18.7 / 18.7          | 13.9 / 13.9           | 33%  | too few frames to judge |
| `myprofile/female`          | 224    | 7.5 / 11.5           | 4.2 / 4.7             | 0%   | smooth                  |
| `myprofile/male`            | 227    | 2.4 / 4.1            | 6.1 / 6.5             | 0%   | smooth                  |
| `myprofile/birthday`        | 224    | 11.1 / 11.5          | 10.5 / 12.6           | 4%   | **hitches**             |
| `myprofile/wheel`           | 262    | 3.6 / 4.1            | 10.1 / 11.2           | 2%   | smooth                  |
| `myprofile/away`            | 113    | 4.6 / 6.8            | 10.6 / 12.3           | 4%   | **hitches**             |
| `reportmore/more`           | 178    | 11.1 / 11.3          | 4.5 / 7.3             | 2%   | smooth                  |
| `reportmore/menu-home`      | 98     | 13.7 / 13.7          | 8.7 / 8.7             | 12%  | **hitches**             |
| `code/apply`                | 6      | 8.1 / 8.1            | 3.9 / 3.9             | 0%   | too few frames to judge |
| `bellitem/item`             | 4      | 1.2 / 1.2            | 8.3 / 8.3             | 0%   | too few frames to judge |
| `bellitem/back`             | 6      | 4.7 / 4.7            | 7.2 / 7.2             | 0%   | too few frames to judge |
| `place/open`                | 328    | 5.2 / 7.4            | 12.5 / 13.3           | 13%  | **hitches**             |
| `place/map`                 | 102    | 13.3 / 20.5          | 9.7 / 11.2            | 15%  | **hitches**             |
| `place/map-back`            | 167    | 18.9 / 20.5          | 7.5 / 7.7             | 2%   | one slow frame          |
| `cartedit/remove`           | 54     | 30.7 / 30.7          | 9.8 / 9.8             | 6%   | **hitches**             |
| `myprofile/name`            | 146    | 10.7 / 11.3          | 8.0 / 8.1             | 1%   | smooth                  |
| `myprofile/type`            | 56     | 4.9 / 4.9            | 5.0 / 5.0             | 0%   | smooth                  |
| `myprofile/keys-away`       | 94     | 13.3 / 13.3          | 11.0 / 11.0           | 14%  | **hitches**             |
| `dock/pill`                 | 161    | 14.9 / 16.6          | 8.8 / 9.2             | 3%   | smooth                  |
| `dock/pick`                 | 106    | 27.9 / 58.8          | 11.2 / 15.3           | 3%   | one slow frame          |
| `dock/back`                 | 7      | 23.6 / 23.6          | 13.3 / 13.3           | 57%  | too few frames to judge |
| `cartedit/more`             | 227    | 3.3 / 5.1            | 4.3 / 6.5             | 0%   | smooth                  |
| `code/remove`               | 6      | 10.9 / 10.9          | 2.7 / 2.7             | 17%  | too few frames to judge |
| `account2/faq`              | 162    | 13.9 / 14.8          | 8.7 / 10.1            | 3%   | smooth                  |
| `account2/faq-open`         | 228    | 2.9 / 3.2            | 4.7 / 5.8             | 0%   | smooth                  |
| `account2/faq-shut`         | 228    | 3.5 / 5.5            | 4.1 / 4.5             | 0%   | smooth                  |
| `account2/faq-scroll`       | 1038   | 1.5 / 4.2            | 6.8 / 21.4            | 1%   | one slow frame          |
| `account2/faq-back`         | 158    | 2.7 / 2.9            | 8.6 / 9.9             | 1%   | smooth                  |
| `account2/terms`            | 154    | 21.9 / 23.8          | 9.9 / 10.1            | 4%   | **hitches**             |
| `account2/terms-scroll`     | 1036   | 1.2 / 2.1            | 5.7 / 23.9            | 0%   | one slow frame          |
| `account2/terms-back`       | 156    | 2.4 / 3.0            | 5.8 / 8.1             | 0%   | smooth                  |
| `account2/everywhere`       | 224    | 3.7 / 9.4            | 7.7 / 14.8            | 2%   | smooth                  |
| `account2/everywhere-no`    | 63     | 3.4 / 3.4            | 12.3 / 12.3           | 5%   | **hitches**             |
| `account2/delete`           | 154    | 11.4 / 17.1          | 7.9 / 8.0             | 2%   | one slow frame          |
| `account2/delete-back`      | 154    | 3.0 / 3.1            | 10.5 / 10.6           | 1%   | smooth                  |

Two steps gave no frames and are left out: the press on a banner, which opened nothing, and the map at rest, which asks for none.

## The checklist

Every press, sheet, message, opening, movement and scroll found in the code: 467 lines, those that share an answer together. "Tried as" is the step of the table above.

| File                                          | Lines                           | Tried as                    | Result                                                                                                                                   |
| --------------------------------------------- | ------------------------------- | --------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| `account/addresses_screen.dart`               | 45                              |                             | Not tried or not measured: a message after an answer of the server; all writes were refused in the study                                 |
| `account/addresses_screen.dart`               | 55                              | `address/remove`            | smooth: 2% late of 225, worst 15 ms                                                                                                      |
| `account/addresses_screen.dart`               | 62                              | `address/remove-no`         | **hitches**: 5% late of 60, worst 12 ms                                                                                                  |
| `account/addresses_screen.dart`               | 67, 120                         | `address/remove`            | smooth: 2% late of 225, worst 15 ms; the dialog only; the yes was not pressed                                                            |
| `account/addresses_screen.dart`               | 103                             | `address/edit`              | **hitches**: 4% late of 148, worst 26 ms                                                                                                 |
| `account/addresses_screen.dart`               | 112                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `account/addresses_screen.dart`               | 131                             | `pin/form`                  | **hitches**: 4% late of 155, worst 20 ms                                                                                                 |
| `account/addresses_screen.dart`               | 140                             |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `account/addresses_screen.dart`               | 84                              | `account/addresses-scroll`  | one slow frame: 1% late of 1060, worst 24 ms                                                                                             |
| `account/addresses_screen.dart`               | 144                             |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `account/address_form_screen.dart`            | 104                             |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `account/address_form_screen.dart`            | 131                             | `pin/open`                  | **hitches**: 4% late of 112, worst 15 ms                                                                                                 |
| `account/address_form_screen.dart`            | 158                             | `address/label`             | smooth: 0% late of 226, worst 7 ms                                                                                                       |
| `account/address_form_screen.dart`            | 228                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `account/address_form_screen.dart`            | 253                             |                             | Not tried or not measured: typing in the address fields; the same Material field measured in suggest and report                          |
| `account/address_form_screen.dart`            | 107, 144                        |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `account/address_form_screen.dart`            | 121                             | `address/scroll`            | one slow frame: 0% late of 1004, worst 27 ms                                                                                             |
| `account/delete_account_screen.dart`          | 146, 160, 166                   |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `account/delete_account_screen.dart`          | 137                             | `account2/delete`           | one slow frame: 2% late of 154, worst 17 ms                                                                                              |
| `account/favourites_screen.dart`              | 21                              |                             | Not tried or not measured: pull to refresh; the same Material part measured in orders/pull                                               |
| `account/favourites_screen.dart`              | 33, 29                          |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `account/favourites_screen.dart`              | 23                              |                             | Not tried or not measured: the empty list was not staged                                                                                 |
| `account/favourites_screen.dart`              | 26                              | `account/favourites-scroll` | one slow frame: 1% late of 1022, worst 23 ms                                                                                             |
| `account/favourites_screen.dart`              | 38                              |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `account/my_account_screen.dart`              | 77                              | `account/profile`           | smooth: 3% late of 158, worst 12 ms                                                                                                      |
| `account/my_account_screen.dart`              | 83                              | `account/addresses`         | **hitches**: 4% late of 157, worst 17 ms                                                                                                 |
| `account/my_account_screen.dart`              | 88                              | `tabs/orders-2`             | one slow frame: 3% late of 157, worst 30 ms; the same tab change                                                                         |
| `account/my_account_screen.dart`              | 93                              | `account/favourites`        | **hitches**: 6% late of 157, worst 20 ms                                                                                                 |
| `account/my_account_screen.dart`              | 98                              | `account/codes`             | **hitches**: 5% late of 156, worst 16 ms                                                                                                 |
| `account/my_account_screen.dart`              | 103                             | `account/bell`              | too few frames to judge: 33% late of 9, worst 24 ms                                                                                      |
| `account/my_account_screen.dart`              | 108                             | `account2/faq`              | smooth: 3% late of 162, worst 15 ms                                                                                                      |
| `account/my_account_screen.dart`              | 139                             | `account2/terms`            | **hitches**: 4% late of 154, worst 24 ms                                                                                                 |
| `account/my_account_screen.dart`              | 113, 119, 125, 131              |                             | Not tried or not measured: leaves the app (call, WhatsApp, store or phone settings)                                                      |
| `account/my_account_screen.dart`              | 148                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `account/my_account_screen.dart`              | 157, 175                        | `account2/everywhere`       | smooth: 2% late of 224, worst 15 ms                                                                                                      |
| `account/my_account_screen.dart`              | 181                             | `account2/everywhere-no`    | **hitches**: 5% late of 63, worst 12 ms                                                                                                  |
| `account/my_account_screen.dart`              | 186                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `account/my_account_screen.dart`              | 163                             | `account2/delete`           | one slow frame: 2% late of 154, worst 17 ms                                                                                              |
| `account/my_account_screen.dart`              | 72                              | `account/scroll`            | one slow frame: 1% late of 1050, worst 20 ms                                                                                             |
| `account/office_sheet.dart`                   | 37                              |                             | Not tried or not measured: leaves the app (call, WhatsApp, store or phone settings)                                                      |
| `account/office_sheet.dart`                   | 23                              |                             | Not tried or not measured: needs an account with dues                                                                                    |
| `browsing/all_restaurants.dart`               | 177                             |                             | Not tried or not measured: clears a category without restaurants; not staged                                                             |
| `browsing/all_restaurants.dart`               | 61                              | first pass                  | category: 6% late, 2% with the fix                                                                                                       |
| `browsing/all_restaurants.dart`               | 161                             | first pass                  | category row fling: 12 frames, too few                                                                                                   |
| `browsing/banner_list_screen.dart`            | 39, 35                          |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `browsing/banner_list_screen.dart`            | 25                              |                             | Not tried or not measured: the two banners tried did not open a page of this kind                                                        |
| `browsing/banner_list_screen.dart`            | 44                              |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `browsing/banner_strip.dart`                  | 197, 203                        |                             | Not tried or not measured: the press on a banner opened no page in the study (0 frames); the opening itself is that of a card            |
| `browsing/banner_strip.dart`                  | 144, 267                        | `banner/swipe`              | smooth: 0% late of 523, worst 8 ms                                                                                                       |
| `browsing/category_row.dart`                  | 252, 302, 376, 124              | first pass                  | category: 6% late, 2% with the fix                                                                                                       |
| `browsing/category_row.dart`                  | 54, 232                         | first pass                  | category row fling: 12 frames, too few                                                                                                   |
| `browsing/heart_button.dart`                  | 133, 80, 147, 151               | first pass                  | heart: 0%                                                                                                                                |
| `browsing/heart_button.dart`                  | 198                             | `restaurant/heart`          | smooth: 0% late of 228, worst 6 ms                                                                                                       |
| `browsing/home_section.dart`                  | 72, 77                          | `sections/all`              | **hitches**: 16% late of 242, worst 18 ms                                                                                                |
| `browsing/home_section.dart`                  | 101                             | first pass                  | row fling: 12 frames, too few                                                                                                            |
| `browsing/home_section.dart`                  | 149                             | `sections/scroll`           | one slow frame: 0% late of 989, worst 24 ms                                                                                              |
| `browsing/home_section.dart`                  | 156                             |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `browsing/home_sections.dart`                 | 377                             |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `browsing/home_sections.dart`                 | 196                             | first pass                  | home scroll 0%, fling 1%                                                                                                                 |
| `browsing/home_sections.dart`                 | 222, 296, 360, 396              | first pass                  | category: 6% late, 2% with the fix                                                                                                       |
| `browsing/home_sections.dart`                 | 479                             |                             | Not tried or not measured: the narrow empty state was not staged                                                                         |
| `browsing/home_sections.dart`                 | 501                             |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `browsing/price_report_screen.dart`           | 72                              |                             | Not tried or not measured: a message after an answer of the server; all writes were refused in the study                                 |
| `browsing/price_report_screen.dart`           | 102                             | `price/pick`                | **hitches**: 12% late of 108, worst 22 ms                                                                                                |
| `browsing/price_report_screen.dart`           | 121, 132                        |                             | Not tried or not measured: typing; the same Material field measured in report and suggest                                                |
| `browsing/price_report_screen.dart`           | 139                             |                             | Not tried or not measured: opens the camera or the gallery                                                                               |
| `browsing/price_report_screen.dart`           | 145                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `browsing/price_report_screen.dart`           | 89                              | `price/open`                | one slow frame: 2% late of 150, worst 33 ms                                                                                              |
| `browsing/restaurant_card.dart`               | 294, 303                        | `restaurant/open`           | **hitches**: 15% late of 224, worst 25 ms                                                                                                |
| `browsing/restaurant_card.dart`               | 559, 574                        |                             | Not tried or not measured: the card of the long list; the same opening as the small card                                                 |
| `browsing/restaurant_list.dart`               | 58                              | `search/open`               | too few frames to judge: 31% late of 16, worst 11 ms                                                                                     |
| `browsing/restaurant_screen.dart`             | 73                              |                             | Not tried or not measured: the bar's cart link; the plain opening of a page                                                              |
| `browsing/restaurant_screen.dart`             | 87                              |                             | Not tried or not measured: the same press as the heart                                                                                   |
| `browsing/restaurant_screen.dart`             | 194                             | `restaurant/prices`         | smooth: 2% late of 222, worst 16 ms                                                                                                      |
| `browsing/restaurant_screen.dart`             | 202                             | `price/open`                | one slow frame: 2% late of 150, worst 33 ms                                                                                              |
| `browsing/restaurant_screen.dart`             | 209                             | `restaurant/prices-ok`      | **hitches**: 5% late of 59, worst 12 ms                                                                                                  |
| `browsing/restaurant_screen.dart`             | 218, 298                        | `restaurant/hours`          | smooth: 0% late of 225, worst 7 ms                                                                                                       |
| `browsing/restaurant_screen.dart`             | 300                             | `restaurant/hours-back`     | smooth: 0% late of 66, worst 8 ms                                                                                                        |
| `browsing/restaurant_screen.dart`             | 228                             | `restaurant/type`           | too few frames to judge: 56% late of 9, worst 10 ms                                                                                      |
| `browsing/restaurant_screen.dart`             | 284                             | `item/open`                 | one slow frame: 1% late of 222, worst 19 ms                                                                                              |
| `browsing/restaurant_screen.dart`             | 285                             | `item/open-again`           | smooth: 1% late of 224, worst 14 ms                                                                                                      |
| `browsing/restaurant_screen.dart`             | 92                              |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `browsing/restaurant_screen.dart`             | 122                             | `restaurant/scroll`         | one slow frame: 0% late of 1052, worst 25 ms                                                                                             |
| `browsing/trade.dart`                         | 10, 11, 25, 28, 34, 51, 77, 81  | first pass                  | category: 6% late, 2% with the fix                                                                                                       |
| `cart/cart_screen.dart`                       | 59                              |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `cart/cart_screen.dart`                       | 67                              | `cart/continue`             | **hitches**: 5% late of 148, worst 29 ms                                                                                                 |
| `cart/cart_screen.dart`                       | 119                             |                             | Not tried or not measured: less: the same change as more                                                                                 |
| `cart/cart_screen.dart`                       | 125                             | `cartedit/more`             | smooth: 0% late of 227, worst 7 ms                                                                                                       |
| `cart/cart_screen.dart`                       | 131, 133                        | `cartedit/edit`             | one slow frame: 1% late of 212, worst 31 ms                                                                                              |
| `cart/cart_screen.dart`                       | 145                             | `cartedit/remove`           | **hitches**: 6% late of 54, worst 31 ms                                                                                                  |
| `cart/cart_screen.dart`                       | 34, 56                          |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `cart/cart_screen.dart`                       | 43                              |                             | Not tried or not measured: one line only, nothing to scroll                                                                              |
| `cart/item_sheet.dart`                        | 12, 20                          | `item/open`                 | one slow frame: 1% late of 222, worst 19 ms                                                                                              |
| `cart/item_sheet.dart`                        | 107, 120, 124                   |                             | Not tried or not measured: the question of another restaurant's cart; the home's form of it is measured in again/press                   |
| `cart/item_sheet.dart`                        | 190                             | `item/extra`                | smooth: 1% late of 227, worst 9 ms                                                                                                       |
| `cart/item_sheet.dart`                        | 210, 218                        |                             | Not tried or not measured: the item's counter                                                                                            |
| `cart/item_sheet.dart`                        | 235                             |                             | Not tried or not measured: typing in the item's note                                                                                     |
| `cart/item_sheet.dart`                        | 244                             |                             | Not tried or not measured: pressed once to fill the cart, not measured                                                                   |
| `cart/item_sheet.dart`                        | 155                             | `item/scroll`               | one slow frame: 2% late of 407, worst 27 ms                                                                                              |
| `checkout/checkout_screen.dart`               | 125                             |                             | Not tried or not measured: a message after an answer of the server; all writes were refused in the study                                 |
| `checkout/checkout_screen.dart`               | 153, 164, 168                   |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `checkout/checkout_screen.dart`               | 182, 191, 195, 350              |                             | Not tried or not measured: asks the phone for its position permission                                                                    |
| `checkout/checkout_screen.dart`               | 269                             |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `checkout/checkout_screen.dart`               | 274                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `checkout/checkout_screen.dart`               | 314                             | `checkout/address`          | smooth: 0% late of 228, worst 7 ms                                                                                                       |
| `checkout/checkout_screen.dart`               | 364                             |                             | Not tried or not measured: the pin's page, measured in pin/open                                                                          |
| `checkout/checkout_screen.dart`               | 423, 437                        |                             | Not tried or not measured: need a new address with a pin                                                                                 |
| `checkout/checkout_screen.dart`               | 470                             | `checkout/note`             | smooth: 1% late of 226, worst 11 ms                                                                                                      |
| `checkout/checkout_screen.dart`               | 503, 510                        | `checkout/pay`              | smooth: 0% late of 228, worst 8 ms                                                                                                       |
| `checkout/checkout_screen.dart`               | 545                             | `code/remove`               | too few frames to judge: 17% late of 6, worst 11 ms                                                                                      |
| `checkout/checkout_screen.dart`               | 567                             |                             | Not tried or not measured: typing a code by hand                                                                                         |
| `checkout/checkout_screen.dart`               | 604                             | `code/apply`                | too few frames to judge: 0% late of 6, worst 8 ms                                                                                        |
| `checkout/checkout_screen.dart`               | 647                             | `code/apply`                | too few frames to judge: 0% late of 6, worst 8 ms                                                                                        |
| `checkout/checkout_screen.dart`               | 662, 669, 674                   |                             | Not tried or not measured: the question of replacing a code; one code only in the data                                                   |
| `checkout/checkout_screen.dart`               | 744                             |                             | Not tried or not measured: typing in the address fields                                                                                  |
| `checkout/checkout_screen.dart`               | 236                             | `checkout/scroll`           | one slow frame: 0% late of 939, worst 25 ms                                                                                              |
| `checkout/checkout_screen.dart`               | 266, 345                        |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `checkout/quote_widgets.dart`                 | 41, 126                         |                             | Not tried or not measured: the actions of a refused quote; not staged                                                                    |
| `checkout/quote_widgets.dart`                 | 161, 174                        |                             | Not tried or not measured: stands still                                                                                                  |
| `codes/my_codes_screen.dart`                  | 28                              |                             | Not tried or not measured: pull to refresh; measured in orders/pull                                                                      |
| `codes/my_codes_screen.dart`                  | 69                              |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `codes/my_codes_screen.dart`                  | 155                             |                             | Not tried or not measured: the use of a code goes to a restaurant or the home                                                            |
| `codes/my_codes_screen.dart`                  | 29                              | `account/codes-scroll`      | one slow frame: 0% late of 1004, worst 25 ms                                                                                             |
| `codes/my_codes_screen.dart`                  | 73                              |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `content.dart`                                | 119                             |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `content.dart`                                | 103                             | `account2/faq-scroll`       | one slow frame: 1% late of 1038, worst 21 ms                                                                                             |
| `content.dart`                                | 123                             |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `food/food_art.dart`                          | 32, 56                          | first pass                  | category: 6% late, 2% with the fix                                                                                                       |
| `fox/fox.dart`                                | 239, 254, 345                   | first pass                  | sign-in: phone to code 8-9% late, 1-2% with the fix; the drawing itself is not the cause                                                 |
| `fox/order_fox.dart`                          | 108, 158, 190                   | first pass                  | at rest: 126 frames a second for ever                                                                                                    |
| `home/again_rail.dart`                        | 348, 358                        |                             | Not tried or not measured: needs a finished reorder, which the study refused                                                             |
| `home/again_rail.dart`                        | 369                             | `again/press`               | smooth: 1% late of 245, worst 14 ms                                                                                                      |
| `home/again_rail.dart`                        | 386                             | `again/press`               | smooth: 1% late of 245, worst 14 ms                                                                                                      |
| `home/again_rail.dart`                        | 407                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `home/again_rail.dart`                        | 413                             | `again/keep`                | smooth: 2% late of 118, worst 10 ms                                                                                                      |
| `home/again_rail.dart`                        | 74                              | first pass                  | row fling: 12 frames, too few                                                                                                            |
| `home/again_rail.dart`                        | 343                             |                             | Not tried or not measured: the change to «في السلة» needs a finished reorder                                                             |
| `home/ask_view.dart`                          | 135, 147                        |                             | Not tried or not measured: asks the phone for its position permission                                                                    |
| `home/ask_view.dart`                          | 160                             |                             | Not tried or not measured: needs a customer without a place                                                                              |
| `home/ask_view.dart`                          | 176                             |                             | Not tried or not measured: needs a customer without a place                                                                              |
| `home/ask_view.dart`                          | 218, 230                        |                             | Not tried or not measured: leaves the app (call, WhatsApp, store or phone settings)                                                      |
| `home/ask_view.dart`                          | 252, 267                        |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `home/dock.dart`                              | 331, 457                        | `dock/pill`                 | smooth: 3% late of 161, worst 17 ms                                                                                                      |
| `home/dock.dart`                              | 350, 356                        | first pass                  | order bar opens: 10% late                                                                                                                |
| `home/dock.dart`                              | 511                             | `dock/pick`                 | one slow frame: 3% late of 106, worst 59 ms                                                                                              |
| `home/dock.dart`                              | 614, 620                        | `cart/open`                 | **hitches**: 11% late of 314, worst 18 ms                                                                                                |
| `home/dock.dart`                              | 143, 196                        | first pass                  | scroll with an order: 1%; weak 21%, 14% with the fix                                                                                     |
| `home/glide.dart`                             | 14                              | first pass                  | tabs: 4%                                                                                                                                 |
| `home/header.dart`                            | 63                              | `search/tab`                | one slow frame: 3% late of 232, worst 20 ms                                                                                              |
| `home/header.dart`                            | 128, 136                        | first pass                  | bell: 4% late, 2% with the fix                                                                                                           |
| `home/notices.dart`                           | 152, 153, 177, 193              |                             | Not tried or not measured: needs an account with dues, new terms or no connection; the notice of the stop alone was staged (stop/scroll) |
| `home/notices.dart`                           | 212, 217                        |                             | Not tried or not measured: leaves the app (call, WhatsApp, store or phone settings)                                                      |
| `home/opening.dart`                           | 18, 113, 231, 272               | `restaurant/open`           | **hitches**: 15% late of 224, worst 25 ms                                                                                                |
| `home/order_card.dart`                        | 212, 219                        | `two/list`                  | **hitches**: 11% late of 311, worst 33 ms                                                                                                |
| `home/order_card.dart`                        | 132                             |                             | Not tried or not measured: the row of several orders was not swiped                                                                      |
| `home/order_card.dart`                        | 313, 381, 563                   | first pass                  | an order comes 2%, changes 2%, goes 3%                                                                                                   |
| `home/parts.dart`                             | 174                             |                             | Not tried or not measured: the note about a saved address; not staged                                                                    |
| `home/parts.dart`                             | 287                             |                             | Not tried or not measured: a message after an answer of the server; all writes were refused in the study                                 |
| `home/parts.dart`                             | 333, 398, 461                   |                             | Not tried or not measured: the empty and failed states were not staged                                                                   |
| `home/parts.dart`                             | 105, 115                        | first pass                  | an order changes its stage: 2%                                                                                                           |
| `home/parts.dart`                             | 366                             |                             | Not tried or not measured: the empty and failed states were not staged                                                                   |
| `home/place_panel.dart`                       | 465                             |                             | Not tried or not measured: asks the phone for its position permission                                                                    |
| `home/place_panel.dart`                       | 477                             | `place/map`                 | **hitches**: 15% late of 102, worst 21 ms                                                                                                |
| `home/place_panel.dart`                       | 507, 628, 681                   | first pass                  | place closed or an address chosen: 0% with one address                                                                                   |
| `home/place_panel.dart`                       | 551, 598, 605                   |                             | Not tried or not measured: guest and failed states not staged                                                                            |
| `home/place_panel.dart`                       | 192                             | `place/open`                | **hitches**: 13% late of 328, worst 13 ms                                                                                                |
| `home/place_panel.dart`                       | 446                             |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `home/place_panel.dart`                       | 487                             |                             | Not tried or not measured: not scrolled                                                                                                  |
| `home/place_pill.dart`                        | 79                              | `place/open`                | **hitches**: 13% late of 328, worst 13 ms                                                                                                |
| `home/place_pill.dart`                        | 113, 127                        | first pass                  | place: 0% with one address                                                                                                               |
| `home/pull.dart`                              | 12, 180                         | first pass                  | home refresh: 1%                                                                                                                         |
| `home/rolling_digits.dart`                    | 79                              |                             | Not tried or not measured: the change of an amount alone was not measured; its text measuring is in finding 6                            |
| `home/stage.dart`                             | 21                              | first pass                  | home scroll 0%, fling 1%                                                                                                                 |
| `home/steady.dart`                            | 9, 56                           | first pass                  | category: 6% late, 2% with the fix                                                                                                       |
| `home/tab_guest.dart`                         | 69, 109, 42                     |                             | Not tried or not measured: a guest's tab; the study was signed in                                                                        |
| `location/pin_screen.dart`                    | 53                              |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `notifications/notifications_off_banner.dart` | 43, 48                          |                             | Not tried or not measured: needs notifications off in the phone's settings                                                               |
| `notifications/notifications_screen.dart`     | 48                              |                             | Not tried or not measured: pull to refresh; measured in orders/pull                                                                      |
| `notifications/notifications_screen.dart`     | 67                              | `bellitem/item`             | too few frames to judge: 0% late of 4, worst 8 ms                                                                                        |
| `notifications/notifications_screen.dart`     | 77                              |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `notifications/notifications_screen.dart`     | 57                              | `account/bell-scroll`       | one slow frame: 0% late of 1002, worst 23 ms                                                                                             |
| `notifications/notifications_screen.dart`     | 81                              |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `orders/active_orders_bar.dart`               | 30, 45                          |                             | Not tried or not measured: the bar on the other tabs; the plain opening of a page                                                        |
| `orders/cancel_order_sheet.dart`              | 13                              | `active/cancel`             | **hitches**: 6% late of 94, worst 10 ms                                                                                                  |
| `orders/cancel_order_sheet.dart`              | 95                              |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `orders/cancel_order_sheet.dart`              | 100                             | `active/reason`             | smooth: 0% late of 227, worst 10 ms                                                                                                      |
| `orders/cancel_order_sheet.dart`              | 123                             |                             | Not tried or not measured: typing in the note                                                                                            |
| `orders/cancel_order_sheet.dart`              | 134                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `orders/cancel_order_sheet.dart`              | 90                              |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `orders/door_ring.dart`                       | 82, 87, 203, 216                |                             | Not tried or not measured: the captain at the door was not staged                                                                        |
| `orders/my_orders_screen.dart`                | 29                              | `orders/pull`               | one slow frame: 1% late of 258, worst 21 ms                                                                                              |
| `orders/my_orders_screen.dart`                | 53, 59, 72, 68                  |                             | Not tried or not measured: an older page of orders and a failed read were not staged                                                     |
| `orders/my_orders_screen.dart`                | 105                             | `orders/open`               | too few frames to judge: 31% late of 13, worst 19 ms                                                                                     |
| `orders/my_orders_screen.dart`                | 38                              | `orders/scroll`             | one slow frame: 0% late of 996, worst 22 ms                                                                                              |
| `orders/my_orders_screen.dart`                | 50, 77                          |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `orders/order_again_section.dart`             | 35, 60, 85, 109, 115, 120       |                             | Not tried or not measured: not pressed: it empties the cart; the home's form is measured in again/press                                  |
| `orders/order_again_section.dart`             | 132, 136, 142                   |                             | Not tried or not measured: a message after an answer of the server; all writes were refused in the study                                 |
| `orders/order_help_sheet.dart`                | 18                              | `active/help`               | smooth: 1% late of 222, worst 10 ms                                                                                                      |
| `orders/order_help_sheet.dart`                | 45, 51                          |                             | Not tried or not measured: leaves the app (call, WhatsApp, store or phone settings)                                                      |
| `orders/order_help_sheet.dart`                | 60                              |                             | Not tried or not measured: the questions page                                                                                            |
| `orders/order_help_sheet.dart`                | 70                              | `active/cancel`             | **hitches**: 6% late of 94, worst 10 ms                                                                                                  |
| `orders/order_screen.dart`                    | 50                              |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `orders/order_screen.dart`                    | 73                              |                             | Not tried or not measured: a message after an answer of the server; all writes were refused in the study                                 |
| `orders/order_screen.dart`                    | 100                             | `active/help`               | smooth: 1% late of 222, worst 10 ms                                                                                                      |
| `orders/order_screen.dart`                    | 106                             | `active/pull`               | one slow frame: 1% late of 268, worst 20 ms                                                                                              |
| `orders/order_screen.dart`                    | 137, 162                        |                             | Not tried or not measured: the codes page; measured in account/codes                                                                     |
| `orders/order_screen.dart`                    | 238                             |                             | Not tried or not measured: needs a failed route                                                                                          |
| `orders/order_screen.dart`                    | 419                             | `active/cancel`             | **hitches**: 6% late of 94, worst 10 ms                                                                                                  |
| `orders/order_screen.dart`                    | 54                              |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `orders/order_screen.dart`                    | 107                             | `active/scroll`             | one slow frame: 1% late of 957, worst 22 ms                                                                                              |
| `orders/rate_order_sheet.dart`                | 20, 238                         | `rate/sheet`                | smooth: 1% late of 220, worst 14 ms                                                                                                      |
| `orders/rate_order_sheet.dart`                | 32, 68                          |                             | Not tried or not measured: a message after an answer of the server; all writes were refused in the study                                 |
| `orders/rate_order_sheet.dart`                | 97                              |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `orders/rate_order_sheet.dart`                | 144                             | `rate/star`                 | smooth: 1% late of 225, worst 13 ms                                                                                                      |
| `orders/rate_order_sheet.dart`                | 158                             | `rate/chip`                 | smooth: 1% late of 226, worst 10 ms                                                                                                      |
| `orders/rate_order_sheet.dart`                | 172                             |                             | Not tried or not measured: typing in the comment                                                                                         |
| `orders/rate_order_sheet.dart`                | 88                              |                             | Not tried or not measured: not scrolled                                                                                                  |
| `orders/report_problem_screen.dart`           | 69                              |                             | Not tried or not measured: a message after an answer of the server; all writes were refused in the study                                 |
| `orders/report_problem_screen.dart`           | 98                              |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `orders/report_problem_screen.dart`           | 103                             | `rate/type`                 | smooth: 0% late of 227, worst 8 ms                                                                                                       |
| `orders/report_problem_screen.dart`           | 126                             |                             | Not tried or not measured: less: the same change as more                                                                                 |
| `orders/report_problem_screen.dart`           | 137                             | `reportmore/more`           | smooth: 2% late of 178, worst 11 ms                                                                                                      |
| `orders/report_problem_screen.dart`           | 161                             |                             | Not tried or not measured: typing in the note                                                                                            |
| `orders/report_problem_screen.dart`           | 168                             |                             | Not tried or not measured: opens the camera or the gallery                                                                               |
| `orders/report_problem_screen.dart`           | 174                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `orders/report_problem_screen.dart`           | 93                              | `rate/report-scroll`        | one slow frame: 0% late of 1014, worst 27 ms                                                                                             |
| `orders/report_section.dart`                  | 34                              |                             | Not tried or not measured: needs an order sent again                                                                                     |
| `orders/report_section.dart`                  | 50                              | `rate/report`               | one slow frame: 2% late of 157, worst 23 ms                                                                                              |
| `orders/report_section.dart`                  | 75, 81                          |                             | Not tried or not measured: leaves the app (call, WhatsApp, store or phone settings)                                                      |
| `profile/birthday_sheet.dart`                 | 28, 34                          | `myprofile/birthday`        | **hitches**: 4% late of 224, worst 13 ms                                                                                                 |
| `profile/birthday_sheet.dart`                 | 211, 221                        | `myprofile/away`            | **hitches**: 4% late of 113, worst 12 ms; closed with Back; its two buttons were not pressed                                             |
| `profile/birthday_sheet.dart`                 | 292                             |                             | Not tried or not measured: a press on a value of the wheel                                                                               |
| `profile/birthday_sheet.dart`                 | 296, 304                        | `myprofile/wheel`           | smooth: 2% late of 262, worst 11 ms                                                                                                      |
| `profile/complete_profile_screen.dart`        | 95, 391                         | first pass                  | birthday sheet: opens 8% late (2% with the fix), closes 8% (1%)                                                                          |
| `profile/complete_profile_screen.dart`        | 240, 498                        | first pass                  | refused with errors shown: 1%                                                                                                            |
| `profile/complete_profile_screen.dart`        | 336, 351                        | first pass                  | typing: 1-2%                                                                                                                             |
| `profile/complete_profile_screen.dart`        | 337, 352                        |                             | Not tried or not measured: the keyboard's own key                                                                                        |
| `profile/complete_profile_screen.dart`        | 408                             |                             | Not tried or not measured: the terms' tick box                                                                                           |
| `profile/complete_profile_screen.dart`        | 416, 422                        |                             | Not tried or not measured: the terms' page                                                                                               |
| `profile/complete_profile_screen.dart`        | 571                             |                             | Not tried or not measured: not scrolled                                                                                                  |
| `profile/profile_screen.dart`                 | 64                              | `myprofile/birthday`        | **hitches**: 4% late of 224, worst 13 ms                                                                                                 |
| `profile/profile_screen.dart`                 | 96, 109                         | `myprofile/type`            | smooth: 0% late of 56, worst 5 ms                                                                                                        |
| `profile/profile_screen.dart`                 | 121                             | `myprofile/female`          | smooth: 0% late of 224, worst 12 ms                                                                                                      |
| `profile/profile_screen.dart`                 | 145                             | `myprofile/birthday`        | **hitches**: 4% late of 224, worst 13 ms                                                                                                 |
| `profile/profile_screen.dart`                 | 172                             |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `profile/profile_screen.dart`                 | 90                              | `account/profile`           | smooth: 3% late of 158, worst 12 ms                                                                                                      |
| `reports/photo_fields.dart`                   | 32, 47, 59, 64                  |                             | Not tried or not measured: opens the camera or the gallery                                                                               |
| `router.dart`                                 | 188                             | `restaurant/open`           | **hitches**: 15% late of 224, worst 25 ms                                                                                                |
| `router.dart`                                 | 209                             | `active/open`               | **hitches**: 11% late of 311, worst 29 ms                                                                                                |
| `router.dart`                                 | 332, 340                        | `sections/all`              | **hitches**: 16% late of 242, worst 18 ms                                                                                                |
| `router.dart`                                 | 354                             | `cart/open`                 | **hitches**: 11% late of 314, worst 18 ms                                                                                                |
| `router.dart`                                 | 376                             | first pass                  | bell: 4% late, 2% with the fix                                                                                                           |
| `router.dart`                                 | 314                             | first pass                  | sign-in opens: 3%                                                                                                                        |
| `scenery/scenery.dart`                        | 90                              | first pass                  | sign-in: phone to code 8-9% late, 1-2% with the fix                                                                                      |
| `scenery/scenery_card.dart`                   | 24                              |                             | Not tried or not measured: fits the phone, nothing to scroll                                                                             |
| `scenery/scenery_card.dart`                   | 31, 48, 50, 73                  | first pass                  | sign-in: phone to code 8-9% late, 1-2% with the fix                                                                                      |
| `search/search_screen.dart`                   | 95                              | `search/type`               | too few frames to judge: 27% late of 33, worst 23 ms                                                                                     |
| `search/search_screen.dart`                   | 96                              |                             | Not tried or not measured: the keyboard's own key                                                                                        |
| `search/search_screen.dart`                   | 124                             |                             | Not tried or not measured: clears the recent searches; not pressed                                                                       |
| `search/search_screen.dart`                   | 132                             | `recent/pick`               | too few frames to judge: 33% late of 33, worst 19 ms                                                                                     |
| `search/search_screen.dart`                   | 165                             | `suggest/open`              | **hitches**: 10% late of 147, worst 18 ms                                                                                                |
| `search/search_screen.dart`                   | 213, 209                        |                             | Not tried or not measured: the retry of a failed read; the failure was not staged                                                        |
| `search/search_screen.dart`                   | 268                             |                             | Not tried or not measured: an item of the results: the plain opening of the restaurant                                                   |
| `search/search_screen.dart`                   | 118                             |                             | Not tried or not measured: two lines only, nothing to scroll                                                                             |
| `search/search_screen.dart`                   | 218                             |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `search/search_screen.dart`                   | 233                             | `search/scroll`             | one slow frame: 1% late of 972, worst 30 ms                                                                                              |
| `search/suggest_screen.dart`                  | 79, 83                          | `suggest/field`             | smooth: 1% late of 157, worst 11 ms; the keyboard's way up; the letters were not measured                                                |
| `search/suggest_screen.dart`                  | 94                              |                             | Not tried or not measured: would really send, save, sign out or delete                                                                   |
| `search/suggest_screen.dart`                  | 69                              |                             | Not tried or not measured: fits the phone, nothing to scroll                                                                             |
| `sign_in/code_step.dart`                      | 88                              | first pass                  | code typed: wrong 6-8% late, right 5-6%                                                                                                  |
| `sign_in/code_step.dart`                      | 109, 115, 129                   |                             | Not tried or not measured: need a failed send, a copied code or a minute of waiting                                                      |
| `sign_in/code_step.dart`                      | 136                             |                             | Not tried or not measured: back to the number                                                                                            |
| `sign_in/code_step.dart`                      | 230                             | first pass                  | code typed: wrong 6-8% late, right 5-6%                                                                                                  |
| `sign_in/parts.dart`                          | 57, 64                          |                             | Not tried or not measured: leaves the app (call, WhatsApp, store or phone settings)                                                      |
| `sign_in/parts.dart`                          | 22, 88, 115                     | first pass                  | sign-in: phone to code 8-9% late, 1-2% with the fix                                                                                      |
| `sign_in/phone_step.dart`                     | 84                              | first pass                  | typing: 1%                                                                                                                               |
| `sign_in/phone_step.dart`                     | 85                              |                             | Not tried or not measured: the keyboard's own key                                                                                        |
| `sign_in/phone_step.dart`                     | 109                             | first pass                  | sign-in: phone to code 8-9% late, 1-2% with the fix                                                                                      |
| `sign_in/sign_in_screen.dart`                 | 158, 171                        | first pass                  | countries: open 7%, close 5%                                                                                                             |
| `sign_in/sign_in_screen.dart`                 | 402                             | first pass                  | typing: 1%                                                                                                                               |
| `sign_in/sign_in_screen.dart`                 | 421                             | first pass                  | code typed: wrong 6-8% late, right 5-6%                                                                                                  |
| `sign_in/sign_in_screen.dart`                 | 514                             |                             | Not tried or not measured: closes the sign-in                                                                                            |
| `sign_in/verified_step.dart`                  | 29                              | first pass                  | code typed: wrong 6-8% late, right 5-6%                                                                                                  |
| `starting_screen.dart`                        | 9                               |                             | Not tried or not measured: a wait mark, on the screen for under 0.2 s with the local server; not measured alone                          |
| `core_ui/button.dart`                         | 91, 126                         |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/chip.dart`                           | 31, 40, 59                      |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/choice.dart`                         | 57, 96, 97                      |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/code_field.dart`                     | 59, 91                          |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/country_picker.dart`                 | 77, 82, 101, 126, 197           |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/digit_entry.dart`                    | 163, 164, 292                   |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/loader.dart`                         | 10, 37                          |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/nav_bar.dart`                        | 52, 183, 235, 354               |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/phone_field.dart`                    | 73, 90, 106, 107, 137, 278, 281 |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/press.dart`                          | 79, 96, 98, 99                  |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/round_button.dart`                   | 27                              |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/sheet.dart`                          | 65, 73, 89, 97                  |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/skeleton.dart`                       | 19, 45                          |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/strip.dart`                          | 152, 174                        |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/text_field.dart`                     | 119, 123, 193                   |                             | Shared part, measured where a screen uses it                                                                                             |
| `core_ui/tick.dart`                           | 38, 44                          |                             | Shared part, measured where a screen uses it                                                                                             |
