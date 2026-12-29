# D.19c The restaurant's page

Status: Done · Tier: T1 · Branch: `feat/restaurant-page`
Spec: CU §4.5, §4.7, §6.2, §8.3 (the search's rule), §9.1, §9.2, §9.3, §9.5, §9.6, Appendix B; RA §10; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md) · Definition of done: CU §19 items 9 and 10 (the menu)

## Goal

A customer sees the approved restaurant page: who it is, whether it delivers now and for how much, and a menu that is quick to move in and to search.

## Plan

The approved drawing is `.claude/state/restaurant/` (owner, 2026-12-28), on the owner's machine only, so this slice is built **locally**. Its states here: `open`, `loved`, `fresh`, `long`, `freeFee`, `busyMode`, `busy`, `paused`, `pausedOps`, `closed`, `holiday`, `notHere`, `follow`, `off`, `search`, `searchNone`, `hours`, `parity`, `loading`, `offline`, `stop`, `failed`, `gone`, `noplace`.

**What it needs first:** three icons (`shop`, `gift`, `stars`) in `icons.dart`, from Solar Linear: their paths are in the drawing's `src/data.js`, to be written as absolute commands by `docs/brand/icons.md`, in the text's colour, never grey; `stars` has its ember, `shop` and `gift` stand beside a text in one colour. And the fox's scene `gone` («المطعم غير متاح حالياً»): its picture `fox/gone.png` was approved with the drawing and is made a vector with Figma's Vectorize, in the browser, as D.18b did. The owner's yes for Figma (2026-12-28) is for this drawing only.

1. **The head** (`restaurant/header.dart`, new): the cover, the logo or what stands for it, the name whole over its lines, the categories («تجريبي» first), the state's message on its ground, the facts band and the rules under it.
   - **The band:** the rating with its number, or «جديد» with the stars; the time; the fee, or a green «مجاني». No time while no order can be taken. **`deliversHere: false`: neither fee nor time**, the minimum in the band, and «تغيير العنوان», which opens the place's panel of D.18c. A fee the server does not know is left out.
   - **The rules:** the minimum, and the free-delivery threshold unless the delivery is free already.
2. **The top bar** (`restaurant/top_bar.dart`, new): back, the search and the heart, solid once the cover is behind it, with the name once the name is.
3. **The menu** (`restaurant/menu_list.dart`, `restaurant/item_row.dart`, new): rows with the photo at the end side, the badge of D.19a (an unknown code shows none), the price or «من», what is unavailable faded in its place with its reason, and a category's window under its title. A row opens the item's page (D.19b), its photo with it; an unavailable one too, for reading.
4. **The categories** (`restaurant/category_tabs.dart`, new) hold under the bar, follow the scroll, and glide the page to the one pressed (`Glide`: a second quick press ends on the last). The last category can reach the top.
   - **First, a measurement:** the tabs need the place of every category, so every row must be laid out. Build it that way with a menu of 150 items and photos loaded only near the screen, and look at the frames of the opening on the owner's phone before the rest. If it drops frames, bring the choice to the owner.
5. **«ابحث في القائمة»** (`restaurant/menu_search.dart`, new) over the page: the server's rule, so «كنافه» finds «كنافة» (`search/search_text.dart`, new, with the examples of `search-text.ts`' tests); what is available first; no result has the fox and the way back to the menu.
6. **«أوقات العمل»** (`restaurant/info_sheets.dart`, new): the seven days from Saturday, a closed one said so, two periods on two lines, today marked by the city's clock, the restaurant's description under them. **«نفس أسعار المحل»:** its words and «أبلغ عن سعر مختلف», as today.
7. **Before and instead of the page** (`restaurant/page_states.dart`, new): the blocks at the page's own heights with the filling mark; nothing kept and no answer, «إعادة المحاولة»; **404, «المطعم غير متاح حالياً»** with the way to the restaurants, also when a kept page was on the screen; **no delivery place, «أين نوصل طلبك؟»**, which opens the place's panel and then the page by itself.
   - Across the top one strip, the stronger first: the emergency stop's message, then no internet with «إعادة المحاولة». Browsing goes on under both.
8. **The cart stays in reach:** the home's cart button moves out of `dock.dart` to `cart/cart_button.dart` (new) and floats on this page (`restaurant/cart_dock.dart`, new). D.19d adds what stands over it.
9. **Spec, in the same pull request:** CU §2.7 U37 (rows and badges), U38 (the description under the hours), U39 (no time while it takes no orders, neither fee nor time where it does not deliver); §9.1, §9.2, §9.3, Appendix B; CU-9 and CU-10 in the checklist; `icons.md` and the brand's README (the scene); `docs/code`.

Size (workflow §3.1): 100 to 140 minutes, two compactions, measured against D.18d (173 minutes on the computer, after a build in the cloud) and D.17 (166, three). The cart on the page is a slice of its own (D.19d), since both together would pass two compactions.

Files:

- The icons and the drawing: `packages/core_ui/lib/src/icons.dart`, `packages/core_ui/test/icons_test.dart`, `packages/core_ui/widgetbook/lib/fox.dart`, `scripts/fox-layers.mjs`, `apps/customer/lib/src/fox/fox_scene.dart`, `apps/customer/test/fox_test.dart`.
- `apps/customer/lib/src`: `restaurant/header.dart`, `restaurant/top_bar.dart`, `restaurant/menu_list.dart`, `restaurant/item_row.dart`, `restaurant/category_tabs.dart`, `restaurant/menu_search.dart`, `restaurant/info_sheets.dart`, `restaurant/page_states.dart`, `restaurant/cart_dock.dart`, `search/search_text.dart`, `cart/cart_button.dart` (eleven new), `browsing/restaurant_screen.dart`, `browsing/restaurant_card.dart` (the logo from plain values), `home/dock.dart`.
- Strings and checks: `app_ar.arb`; `scripts/raw-values.mjs` (`restaurant/`, `restaurant_screen.dart` and `cart_button.dart` join the designed).
- `apps/customer/test`: `restaurant_screen_test.dart`, `category_tabs_test.dart`, `menu_search_test.dart`, `restaurant_layout_test.dart` (four new), `browsing_test.dart`, `offline_browsing_test.dart`, `reports_test.dart`, `opening_test.dart`, `fixtures.dart`.

Tests written first:

- **CU-9:** every element of §9.1; every state of §9.2 with its message, its fact band and nothing that can be added; the operations' message; a pause without an end; a holiday's date.
- **Not here:** no fee, no time; the place changed from the page reads it again and shows them.
- **CU-10:** each reason in its place; a hidden row never; a badge the app does not know; an unavailable item opens.
- **The tabs:** the chosen one follows the scroll both ways; a press reaches its title, the last one too; two quick presses; one category alone.
- **The search:** the server's examples; several words in the name and the description; the available first; no result and back; it keeps the page's place.
- **The states before the page:** a kept page, then 404; 404 at once; a server's error; no connection with and without a kept page; no place, then a place chosen; both strips at once.
- **The hours:** a closed day, two periods, a period over midnight, today by the city's clock with a wrong phone clock.
- **The heart:** a guest signs in and is back; a failure returns it.
- **Layout:** each state with long names and amounts at 390×844 and 360×640, at 100% and at 130% with Android's own table: nothing overflows or is cut, every target is 48.

Checkpoints: the measurement; the icons and the drawing; the head and the states; the menu and the tabs; the search; the sheets; before and instead of the page; spec and evidence.

## Stopped at

Done, but for the movements measured on a phone (`docs/backlog.md`).

## Evidence

- **How the menu is laid out** (point 4; the owner had no phone at hand and asked for the emulator, 2026-12-29): a menu of 150 items, both ways, in a profile build. In the opening the app's own work on its longest frame was 73.9 ms with every row at once (one round), and 12.8 and 17.7 ms (two rounds) a few rows at a time once the page has opened. It is built the second way; a press on a category lays out the rest at once.
- **The movements on the emulator** (the last of those rounds; `measure.mjs menu restaurant`). Only the build column says something: an emulator draws with the computer's processor, so its raster times and its late frames are no judgement of a phone.

  | Step                   | Frames | Build p99 / max (ms) | Raster p99 / max (ms) | Late  |
  | ---------------------- | ------ | -------------------- | --------------------- | ----- |
  | `menu/open`            | 72     | 17.7 / 17.7          | 29.5 / 29.5           | 98.6% |
  | `menu/scroll`          | 170    | 2.7 / 4.1            | 7.5 / 8.3             | 0.0%  |
  | `menu/fling`           | 174    | 3.5 / 3.7            | 18.0 / 21.8           | 23.0% |
  | `menu/choose`          | 45     | 4.8 / 4.8            | 9.3 / 9.3             | 6.7%  |
  | `menu/close`           | 38     | 10.3 / 10.3          | 34.6 / 34.6           | 100%  |
  | `restaurant/open`      | 54     | 9.8 / 9.8            | 23.6 / 23.6           | 98.1% |
  | `restaurant/scroll`    | 172    | 2.6 / 3.7            | 7.9 / 8.5             | 0.6%  |
  | `restaurant/fling`     | 171    | 2.6 / 2.7            | 8.2 / 8.8             | 0.6%  |
  | `restaurant/choose`    | 45     | 2.2 / 2.2            | 17.4 / 17.4           | 48.9% |
  | `restaurant/find`      | 34     | 13.1 / 13.1          | 38.1 / 38.1           | 20.6% |
  | `restaurant/keys-away` | 21     | 2.6 / 2.6            | 5.5 / 5.5             | 0.0%  |
  | `restaurant/found`     | 32     | 2.5 / 2.5            | 8.1 / 8.1             | 0.0%  |
  | `restaurant/close`     | 40     | 7.8 / 7.8            | 31.3 / 31.3           | 97.5% |

  Not measured on a phone here; measured with D.19d ([its table](D.19d-cart-on-the-restaurant-page.md#evidence)).

- **The critic** saw the 23 states by day. Fixed: the loading page's logo and heights, which jumped as the page came (`restaurant_bones_test.dart`); the hours' column; the search's cursor over its first letter; «السلة» beside its number, as drawn. Left: a thin line under the bar before the categories hold, which the approved drawing does not have either.
- **The reviewer** (T1): no blocking finding; fixed, each with a test seen to fail (`restaurant_instead_test.dart`): the phone's back did nothing when the page went away under the open search; a place outside the zones, or one no restaurant serves, was asked for as if none were chosen, and a place the server did not check too; a closed restaurant did not say that it does not deliver here. The drawing has no picture for the two places: they take the home's drawings and approved words.
- **The check:** `node scripts/verify.mjs --changed`, twice, and neither run passed whole. The first passed every step (the customer app's 1074 tests among them) but one test of `raw-values.mjs`, which named this page as not designed yet. The second, after that test was corrected, passed every step but one test of `core_auth`, «retries a refresh that got no answer with the same token»: the known failure on a loaded machine (`docs/backlog.md`, D.19a). It passed alone right after, and no Dart file changed between the two runs. CI decides.
- **What it took:** about 2 h 10 min from 22:52 to 01:00, waits included: inside the plan's 100 to 140 minutes, but with four compactions where it expected two. From the finished code (23:39, the first pictures) to the pull request about 1 h 20 min, against 1 h 55 min for D.19b (19:21 to 21:15). `local-run.mjs screens` took 29 minutes of it: 52 pictures in three modes and four recorded movements, at about 26 s each, while the reviews and the fixes went on beside it. The owner keeps the size rule of workflow §3.1 as it is, and looks at it again after D.19d (2026-12-29).

## Before deploying

New staging APKs of the customer app, with D.19d.

## To check on staging

On a phone, by day and by night: open a restaurant from the home and return; move by the categories; search «كنافه»; close, pause and busy the restaurant from the panel; airplane mode; a suspended restaurant.

## Notes for the next session

- After D.19a (the badge) and D.19b. The rows get their «+» in D.19d: until then an item is added from its page, as today.
- The words of `failed` say to check the internet also when the fault is the server's, as on the home; the owner's decision on both waits in the backlog (D.18d).
- Left out: following the restaurant's state live while the page is open. It is read when the page opens and after no connection, as today; the cart and the checkout ask again.
