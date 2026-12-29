# D.20c The cart's movements

Status: Done · Tier: T2 · Branch: `feat/cart-movements`
Spec: CU §9.2, §10.1; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md#how-the-fox-moves); [performance](../performance/customer-app.md) · Definition of done: CU §19 items 11 and 12 (the cart), with D.20b

## Goal

The cart opens out of its bar with the fox going to his card, and every change moves instead of jumping, smoothly on the owner's phone.

## Plan

The approved drawing is `.claude/state/cart/` (owner, 2026-12-29), on the owner's machine only, so this slice is built **locally**. Its movements are `MOVES` in `src/page.js` (`moves.mjs`). The screen itself, whole and still, is D.20b.

1. **Opening and going back** (`home/opening.dart`, `cart/cart_button.dart`, `restaurant/cart_dock.dart`): the page grows out of the bar and returns to it. The fox goes from the bar to his card and back (`TravelsFrom` and `TravelsTo`, as the logo does); the amount goes from the items' value to the total and back; the button's word changes under the finger. From the home's button, which has no fox, only the page and the amount move.
2. **What is left** (`cart/fox_card.dart`, for both places): the bar goes on from where it was; a mark just reached answers once, and so does «مجاني» on the receipt; the fox's face changes with a small settle.
3. **The lines** (`cart/cart_line.dart`): a removed line closes to the height of «تراجع», and opens again; a line that leaves for good closes under it. The amounts roll (`RollingDigits`).
4. **«راجع» and «تعديل السلة»** (`cart/cart_screen.dart`): the page glides to the first line that waits, or to the counters, which answer once.
5. **The card over the button** (`cart/cart_foot.dart`): it comes down as the one at the top leaves the screen, and the page's end stays where it is.
6. **Reduced motion:** every end state at once. The app's rule for what repeats and what fades holds (`docs/performance/customer-app.md`).
7. **Films** (`cart_layout_test.dart`, `film`): each movement of `MOVES`, and going back begun midway. They are drawn by `local-run.mjs pictures cart` and looked at beside the drawing's own frames.
8. **Measured on the owner's phone,** once, on the slice's last build (`scripts/smoothness/flows.mjs`, a flow `cart`): opening, going back, scrolling, one more, past free delivery, removing and «تراجع», «راجع».
9. **The rest of D.20b's walk,** on the same phone and the same build (owner, 2026-12-30; the phone was in use when that slice was walked):
   - the cart by day;
   - no connection, with the restaurant open;
   - removing with «تراجع»;
   - the mended way round (pull request 552): from the cart «أضف أصنافاً أخرى», then «السلة», then back once, and the page the cart was opened from is there.
10. **Docs:** the brand's README (the heads in the cart, how he moves there), `docs/performance/customer-app.md`, `docs/code`.

Size (workflow §3.1): 90 to 120 minutes and two compactions, measured against the movements of D.19c and D.19d. Apart from D.20b by the owner's choice (2026-12-29): together they were planned at 200 to 250 minutes and four or more compactions, past §3.1's fourth reason.

Files:

- `apps/customer/lib/src`: `cart/cart_screen.dart`, `cart/cart_line.dart`, `cart/cart_receipt.dart`, `cart/cart_foot.dart`, `cart/fox_card.dart`, `cart/cart_button.dart`, `home/opening.dart`, `restaurant/cart_dock.dart`.
- `scripts/smoothness/flows.mjs`, `scripts/smoothness/answers.mjs`, `scripts/smoothness/smoothness.test.mjs`.
- `apps/customer/test`: `cart_moves_test.dart` (new), `cart_layout_test.dart`, `opening_test.dart`, `cart_dock_test.dart`.
- Docs: those of point 10.

Tests written first:

- Each movement of `MOVES` at 0, 35, 70 and 100%.
- The way back begun midway through the opening, and the page left while the fox is on his way: one fox, never two or none.
- The bar gone meanwhile (the last line removed, the cart expired): the page fades.
- A second change while the first still moves; «تراجع» while the line still closes.
- The digits on the button and the receipt never show an amount that is neither the old nor the new one once they rest.
- Everything still with reduced motion.

Checkpoints: opening and going back; the card and the receipt; the lines and «راجع»; films; the phone; docs and evidence.

## Stopped at

Done.

## Evidence

- **Tests:** `cart_moves_test.dart` (24, written first and locked) and `cart_moves_after_review_test.dart` (4, from the review), with the cart's layout, screen and `cart_after_change` tests: "All tests passed!" (267).
- **One locked test corrected** with the owner's yes (2026-12-30): two `pump()` that stood for the first frame of a movement, a line's place that was measured under the card, and an unused import. No expected value changed.
- **Films:** `node scripts/local-run.mjs pictures cart`, 15 movements beside the drawing's frames. The `critic` found nothing that blocks and eight points; five are fixed (the button's two words at once, the bar's words over the line of the delivery, the value beside «متابعة», the home's button that looked like two, the gap over the line «راجع» goes to), with the overlapping titles from the home. Two stay as drawn: the page of an emptied cart is there in one frame, and after «تراجع» the items' value passes through 285 before 260. The tool marks one frame of «opens from the home», the cross-over from orange to the page.
- **Review** (`reviewer`, T2, two rounds): one should-fix (a focus ring was cut) and three minor; all fixed, then none.
- **On the owner's phone** (Samsung A56, by night, 2026-12-30, `local-run.mjs profile` of `a60f3e99`, made-up answers, three rounds). Target: 3% late and nothing over 16.7 ms.

  | Step               | Frames | Build p99 / max (ms) | Raster p99 / max (ms) | Late  | Result         | Why it is over                                                                                                                                                                                                                      |
  | ------------------ | ------ | -------------------- | --------------------- | ----- | -------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
  | `cart/open-home`   | 301    | 16.7 / 20.0          | 10.3 / 11.9           | 40.5% | **hitches**    | the page is drawn at a new scale on each frame, over the home: raster 7 to 9 ms for about 40 frames, on the edge of the 8.3 of a frame. Problem 1 of the study, whose cause stays its item's; the slice did not change that drawing |
  | `cart/close-home`  | 232    | 16.9 / 21.2          | 12.0 / 13.9           | 7.8%  | **hitches**    | the home's first build as it comes back (16 to 29 ms) and the first frames of the shrinking page                                                                                                                                    |
  | `cart/open`        | 224    | 24.7 / 26.3          | 8.4 / 9.7             | 8.0%  | **hitches**    | the page's first build, one frame of 25 to 26 ms (the study, "Suspected, not proven"); raster within the target                                                                                                                     |
  | `cart/free`        | 255    | 14.4 / 14.8          | 4.7 / 4.8             | 3.1%  | **hitches**    | at the target within what two runs differ by; nothing over 16.7 ms                                                                                                                                                                  |
  | `cart/not-free`    | 254    | 11.8 / 15.0          | 4.7 / 4.9             | 1.2%  | smooth         |                                                                                                                                                                                                                                     |
  | `cart/remove`      | 254    | 15.9 / 16.5          | 7.0 / 9.9             | 3.1%  | **hitches**    | at the target within what two runs differ by; nothing over 16.7 ms                                                                                                                                                                  |
  | `cart/undo`        | 254    | 12.1 / 17.1          | 6.0 / 7.1             | 2.4%  | one slow frame | one frame of 17.1 ms                                                                                                                                                                                                                |
  | `cart/scroll`      | 1071   | 4.8 / 10.2           | 8.1 / 24.6            | 1.3%  | one slow frame | one raster of 24.6 ms: the stretch at the list's end (problem 7, the owner's choice)                                                                                                                                                |
  | `cart/close`       | 234    | 21.5 / 22.6          | 6.1 / 7.0             | 1.3%  | one slow frame | the restaurant's first build as it comes back                                                                                                                                                                                       |
  | `cartwaits/review` | 336    | 9.0 / 11.6           | 7.5 / 9.8             | 1.8%  | smooth         |                                                                                                                                                                                                                                     |
  | `cartwaits/close`  | 322    | 7.6 / 27.2           | 14.3 / 18.3           | 9.0%  | **hitches**    | to the home, as `cart/close-home`                                                                                                                                                                                                   |

  Every change inside the cart is within the target or on its edge. What is over it is a page that comes or goes, `cart/open-home` most of all. How much of its 40% this slice added was not measured: the cart of D.20b was never measured. Frame by frame it was 6 to 24 late of about 75, the most at the first opening after a start, which is the one the table counts.

- **The rest of D.20b's walk,** on the same phone and build, each by itself:
  1. By day: the cart, a removed line, the receipt and the way back to the home stand as in the pictures. The phone's look was put back to night.
  2. No connection with the restaurant open: «لا يوجد اتصال بالإنترنت، ولم نحسب المجموع بعد», the fee «لم تُحسب بعد», «إعادة المحاولة»; with the connection back, one press brought the total. The connection was cut at the app's own port, not by the phone's airplane mode.
  3. Removing with «تراجع»: the line came back to its place with its amounts; left alone, «تراجع» went after its 6 seconds.
  4. The way round (pull request 552): the cart opened from the restaurant, «أضف أصنافاً أخرى», «السلة», one back: the restaurant's page, and the next back the home. Opened from the home: one back, the home.
- **The check:** `node scripts/verify.mjs --changed`: "the checks of the change passed", in 3 min 45 s, on the second run. The first found a number of the opening that read as a size (named now, the same value; the only change of the app after the phone's build) and a test of the checkout whose made-up server went on saying "above the maximum" of the smaller cart: it answers for that cart now, and no expectation changed.
- **What it took** (2026-12-30, from 01:33), beside D.20b's:

  | Measure                      | This slice   | Target | D.20b                         |
  | ---------------------------- | ------------ | ------ | ----------------------------- |
  | From finished code to the PR | 47 min       | 45     | 35                            |
  | Emulator, phone and builds   | about 21 min | 15     | 0, then 11 for the walk after |
  | Waiting loops                | 0 min        | 3      | 0                             |

  Both missed. The 47 minutes count the phone's walk, as asked, and about 15 of the check's two runs and what the first found. The phone's build took 9 min 7 s (the native parts were built anew), the server's start about one, the walk and the measuring 11 and the frame-by-frame look 2. Two compactions.

## Before deploying

New staging APKs of the customer app.

## To check on staging

On a phone: open the cart from a restaurant and from the home, and go back; add past free delivery; remove and «تراجع»; the same with the phone's reduced motion on.

## Notes for the next session

- After D.20b.
- From D.20b's critic: «تعديل السلة» only scrolls to the first line, so with the counters already in sight a press seems to do nothing. The counters should answer it, as a notice's action stands out after «راجع».
- The second slice built with `pictures` and `window`, and the harder trial of them, since movements are judged on a phone (owner, 2026-12-30). Note the minutes in the evidence beside D.20b's table, and count the phone's walk and what it leads to: from finished code to the pull request (target 45), emulator, phone and builds (15), waiting loops (3).
- Built locally, by the owner's decision of 2026-12-30 (workflow §7). The small trial in the cloud comes after it (backlog).
- The pages that open from a card are late on the phone (backlog, D.19d): the cart's own numbers go beside theirs, and the cause stays that item's.
- When the owner has accepted the cart on a phone, ask about deleting `.claude/state/cart/`, and `.claude/state/restaurant/` and `.claude/state/home/`, which its drawing reads, if they are still there.
