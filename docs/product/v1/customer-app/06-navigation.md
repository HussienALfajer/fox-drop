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
  - Restaurant page, item sheet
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
