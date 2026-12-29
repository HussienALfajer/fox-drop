# 9. Restaurant page and items

> Part of the [customer app spec](README.md) (CU). A bare "§n" here means CU §n.

## 9.1 Restaurant page

- **Header:**
  - cover, logo, name and categories; without a cover or a logo, what stands for it on the home
  - the rating with the number of ratings, or «جديد» (Q16)
  - the estimate range and the delivery fee for the selected point, or «مجاني»; no time while the restaurant takes no orders, and neither where it does not deliver (U39)
  - the minimum order
  - the free-delivery threshold, when there is one: «توصيل مجاني للطلبات من {المبلغ} فأكثر» (AP §9.12.3)
  - the price-parity badge (§9.5)
  - the heart (§9.6)
- **«أوقات العمل» (opening hours):** a sheet with the weekly schedule (RA §10), from Saturday, today marked by the city's clock, «مغلق طوال اليوم» on a day without hours, and the restaurant's description under it (U38).
- **Menu:** categories in the restaurant's order, with a category bar that follows the scroll and takes the page to the one pressed, and «ابحث في القائمة», which searches the names and the descriptions by the rule of §8.3, what can be ordered first.
- **The cart** floats over the page whenever something is in it, with what is left to the minimum order and to free delivery (U41, §10.2). The cart of another restaurant says whose it is, «سلة {المطعم}», and nothing of what is left.
- **Before and instead of the page:**
  - the kept page while the live one is read, and without a connection, with «لا يوجد اتصال بالإنترنت» and «إعادة المحاولة» (§4.5)
  - «تعذّر تحميل قائمة المطعم» with «إعادة المحاولة», when nothing is kept and no answer comes
  - «المطعم غير متاح حالياً» with the way to the restaurants, for one customers no longer see, also when a kept page was on the screen
  - «أين نوصل طلبك؟» with «تحديد المكان», when no place is chosen yet; the page then opens by itself
  - «خارج منطقة التوصيل حالياً», or «لا توجد مطاعم توصل إلى موقعك حالياً», with «تغيير العنوان», when the chosen place is not served (§7.2)
  - the emergency stop's message over the page, which stays open for browsing (§4.7)

## 9.2 Restaurant states (U6, Q8)

| State (RA §7.1)      | What the customer sees                                                                                                                                  | Can add to the cart |
| -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------- |
| Open                 | Nothing extra                                                                                                                                           | Yes                 |
| Open, busy mode on   | The longer estimate, and «قد يستغرق الطلب وقتاً أطول قليلاً» (Q8)                                                                                         | Yes                 |
| Busy (limit reached) | «المطعم مشغول حالياً، جرّب بعد قليل»                                                                                                                      | No                  |
| Paused (any source)  | «المطعم متوقف مؤقتاً، يعود خلال {المدة}», or «… يعود قريباً» when there is no end time, plus the operations message when operations paused it (AP §9.6.5) | No                  |
| Closed by schedule   | «مغلق — يفتح {اليوم} {الساعة}»                                                                                                                          | No                  |
| Holiday close        | «مغلق حتى {التاريخ}», plus the restaurant's message                                                                                                     | No                  |
| Suspended            | Not shown                                                                                                                                               | —                   |

- In every state except open, the menu stays browsable (U6): an item opens for reading, with its button off and the state above it. The same holds where the restaurant does not deliver: «هذا المطعم لا يوصل إلى هذا العنوان», with «تغيير العنوان» (U39); a closed, busy or paused restaurant shows this under its state.
- **Where nothing can be added,** «+» on the menu's rows is off. Once the message at the top is scrolled away, the foot of the page says why, with or without a cart (U41); over the cart of another restaurant it begins with this one's name, «{المطعم}: {السبب}».
- **A cart from a restaurant that changed state** stays in the app. The cart and checkout show the state message until the restaurant can take orders again. Meanwhile nothing can be added there: «+», «تعديل» and «أضف أصنافاً أخرى» are off, a line opens its item for reading, and taking off and removing stay. A restaurant customers no longer see has a page of its own in the cart's place, «المطعم غير متاح حالياً».

## 9.3 Menu and availability (U7)

- **Hidden** items and categories never appear (RA §9.2).
- **Unavailable items** stay in place, faded, and open for reading but cannot be ordered (U35), with:
  - «يتوفر غداً» when the restaurant switched them off until tomorrow (RA §9.3, R14)
  - «غير متوفر حالياً» otherwise
- **A category outside its availability window** (for example breakfast until 12:00) shows its hours under its title, «من {الساعة} إلى {الساعة}», and its items faded with «متوفر من {الساعة}».
- **Unavailable options** appear faded inside their group and cannot be picked.
- An item whose required option group has fewer available options than its minimum is unavailable (RA §9.3): «يتوفر غداً» when the options off only until tomorrow bring it back to the minimum, «غير متوفر حالياً» otherwise.
- **Badges** (U37): «جديد», «الأكثر طلباً» or «حار» over the item's name (AP §9.6.6).
- **Prices:** an item shows its price. If a required group changes the price, it shows «من {أقل سعر}».
- **«+» (U40),** in the menu and in its search, on every item that is available:
  - without a required choice it adds the item at once, and becomes a counter: «−» takes one off, the last one with a trash in its place, and «+» stops at the most of one line (§9.4)
  - with a required choice, or when the cart holds the item with choices, with a note or on several lines, it opens the item's page; the row says how many are in the cart
  - with another restaurant's cart it asks first (§10.1)

## 9.4 Item page (U35)

- Photo, name, description and price.
- **Option groups** (RA §9.1), each with its rule:
  - «إجباري» (required)
  - «اختر {العدد}» (choose n), «اختر حتى {العدد}» (up to n), or «اختر من {أ} إلى {ب}» (from a to b)
  - with how many are chosen, where more than one can be: «اختر حتى 3، اخترت 2»; «إجباري» becomes «تم» once the choice is made
  - each option with its price delta; in a required choice of one, what it adds over the cheapest available option (U36)
  - a press over the maximum changes nothing, and the rule answers it
- **Price:** «من {أقل سعر}» until the required choices are made: what is chosen, and the cheapest available for the rest. Then the exact price.
- **Quantity:** 1 to 20 per line (fixed), counting what the cart holds of the same line. At the most, the page says so: «الحد 20 للصنف الواحد», or «في سلتك {العدد} منه، والحد 20 للصنف الواحد».
- **Item note:** up to 100 characters (fixed), with the placeholder «مثلاً: بدون بصل». The restaurant sees it (RA §8.4), so it cannot contain a phone number, also one written with spaces or hyphens (Q25). What is left is said from 30 characters on.
- **The add button** shows the line price live: «أضف — {المبلغ}», with «من» while a required choice is missing, and «حفظ — {المبلغ}» on a line of the cart.
- **Validation:** pressed with a required group incomplete, it adds nothing: every such group is marked with «اختر {العدد} على الأقل» («… بقي {العدد}» when some are chosen), and the page goes to the first.
- **Without the item:** a read that failed says «تعذّر تحميل الصنف» with «إعادة المحاولة». An item that left the menu says «غير متوفر حالياً» with «عرض القائمة».
- The same item with different options or notes becomes separate cart lines.

## 9.5 Price parity (U17, Q18)

- **Badge:** every restaurant page shows «نفس أسعار المحل». A tap opens an explanation: «أسعار هذا المطعم في التطبيق هي نفس أسعاره في المحل. إن وجدت فرقاً فأخبرنا.»
- **«أبلغ عن سعر مختلف»** (signed-in customers) opens a form:

  | Field             | Rule                                              |
  | ----------------- | ------------------------------------------------- |
  | Item              | Optional, picked from the menu                    |
  | Price in the shop | Optional, in the base currency                    |
  | Note              | Optional, up to 300 characters                    |
  | Photo             | Optional, 1, for example of the shop's menu board |

- **Sending** creates a ticket of the type «سعر مختلف عن المحل», linked to the restaurant (AP §9.9.1). The app answers «شكراً، سنتحقق من السعر». The resolution, «تم تصحيح السعر» or «السعر صحيح», reaches the customer as a push (AP §9.9.3).
- **Limit:** one report per restaurant per customer per business day (fixed): «أرسلت بلاغاً عن هذا المطعم اليوم».

## 9.6 Favourites (U18)

- A heart on restaurant cards and pages. It changes at once; when the server does not take it, it goes back and the app says «تعذّر حفظ المفضلة. حاول مرة أخرى.» A guest is asked to sign in.
- «حسابي» → «المفضلة» lists the favourite restaurants with their current state and estimate, and only those that deliver to the selected point.
- Favourites belong to the account, so they appear on every device.
