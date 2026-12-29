# 6. Navigation

> Part of the [customer app spec](README.md) (CU). A bare "§n" here means CU §n.

## 6.1 Screen map

- **Bottom bar** (U23): «الرئيسية» in a circle of its own, the other three in one pill, the chosen one in a coloured circle:
  - «الرئيسية» (home)
  - «البحث» (search)
  - «طلباتي» (my orders)
  - «حسابي» (my account)
- **Moving between the tabs:** each tab keeps its place. What opens over a tab covers the bar. The phone's back closes what is open, then returns to «الرئيسية», then from a chosen category to «الكل» (§8.1), then leaves the app. Pressing «الرئيسية» again goes to its top and to «الكل».
- **The active order on the home** (U31): first on the page while an order is active, live (§4.3) for as long as the home is on the screen.
  - **The card:** «طلبك من {المطعم}», the title of §11.2, the five steps of §11.1, and «تتبع الطلب», which opens the order.
  - Large on it: «يصل خلال» with the range until the restaurant accepts, then «يصل حوالي {الساعة}» (§8.4), and at the door «جهّز نقداً» with the amount.
  - «المبلغ نقداً» is what is to be paid now, also after an outcome that changed it (§11.6). When nothing is to be paid it is not there, and at the door the card says «لن تدفع شيئاً».
  - Several orders stand side by side, the newest first. An order that ends leaves the home.
  - **The bar** takes the card's place, pinned above the bottom bar, once the card is scrolled away, while the home asks for a place, and on «البحث»: the state, «طلبك من {المطعم}» and the promised time. Several orders show «طلباتك الجارية» with their count, and open a list. The card and the bar are never shown together, and one of them always is.
- **Floating cart button** (U32): on the home and «البحث» while the cart is not empty, with the item count (every quantity counted) and the items value. Beside the bar it is narrow, and the bar then keeps the state first.
- **Screens:**
  - First location, coming soon
  - Home, a section's restaurants, a banner's restaurants, search
  - Restaurant page, item page
  - Cart, checkout, address picker, address form
  - Order status, order detail, rating, report a problem
  - Sign-in, code, account details
  - «حسابي»: profile, addresses, favourites, «أكوادي», notifications, help, terms, about, delete account

## 6.2 Banners (highest priority first)

1. Forced update or maintenance (blocking)
2. Emergency stop
3. Account state (§5.5)
4. Outside platform hours
5. Terms waiting for acceptance
6. Outside the zones (§7.2)
7. No internet

The home shows one of 2 to 5 and 7 at a time, the strongest that holds, in a strip across its top; the next one shows when it ends (U26). 1 covers the app, and 6 takes the home's place.

## 6.3 The opening scene

«الرحلة إلى بابك» (U42 to U44) is over the first screen while the app starts from nothing, and follows the system's launch screen: the logo on orange, at the same size and place.

- **What it shows:** the road comes up, the fox rides in, and the town goes from orange to the home's own sky and town. He leaves, the first screen rises as one piece with its bottom bar, and the logo goes to its place. «FOX DROP» is written under him on the way.
- **Where the logo lands:** on the mark in the pill of the delivery place; with no place yet, on the pin of the phone the fox holds (§7.1). Any other first screen (an update, maintenance, account details, another question about the place) has no mark: the scene fades from over it.
- **A slow start:** the scene ends on time and the home shows its own waiting state under the landed logo. Only while the session or the kept place is still being read does he ride on, until it is known.
- **A touch** anywhere ends it within 200 ms and presses nothing under it.
- **Not played:** when the app comes back from the background; when a tapped notification started it, which goes straight to its target; with reduced motion, where the logo stays still on the orange until the screen shows.
- **One fox at a time:** the home's fox comes only once the rider has left. The home's messages (§6.2) come once the scene is over.
- **A screen reader** hears the first screen, and nothing of the scene.
