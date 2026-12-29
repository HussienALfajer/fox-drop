# D.20c The cart's movements

Status: Planned · Tier: T2 · Branch: `feat/cart-movements`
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

Points 1 to 7 are built and their tests pass; the films are with the critic. Left: its findings, the phone (points 8 and 9), the check, the review.

## Evidence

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
