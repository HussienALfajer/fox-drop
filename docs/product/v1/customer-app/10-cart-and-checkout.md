# 10. Cart and checkout

> Part of the [customer app spec](README.md) (CU). A bare "§n" here means CU §n.

## 10.1 Cart (U8, Q9)

- **One restaurant:** adding an item from another restaurant, from its page or with «+» on its row (U40), asks, with how many items the cart holds and from which restaurant, whether to empty it and start a new one from the other, with «سلة جديدة» and «إلغاء». It is the same question as «أعد الطلب» on the home.
- **Each line:** the menu's row with what was chosen, its note, its amount, and «{السعر} للواحد» above a quantity of 1; the counter with «−» and «+», where a bin stands for «−» at 1; «تعديل»; and a bin above 1. At the most of one line it says so. «تعديل», like the photo and the name, opens the item's page on that line, with its choices, its note and its quantity, and «حفظ — {المبلغ}» in place of «أضف» (§9.4). A choice that is no longer there is left to choose again. A line saved to be the same as another joins it, up to the most of one line.
- **Kept on the device:** for 24 hours (fixed) after the last change. After that it empties with «انتهت صلاحية سلتك», also while it is open.
- **Removing (U48)** is at once, with «حذفت {الصنف}» and «تراجع» in its place for 6 seconds. «تراجع» puts it back in its place, or joins the same line when that was added again meanwhile. On a cart just emptied «تراجع عن الحذف» stays until the customer leaves, and brings back the code too.
- **Changes since adding:** the cart and checkout show them before the customer can confirm (§10.6); in the cart each stands under its own line (U47):
  - an unavailable item, with «حذف»
  - an unavailable choice, by its name, with «اختر غيره»: the item's page opens with that group in sight, and marked when it must be chosen from
  - choices that no longer fit the item's rules, with «تعديل»
  - a new price: «تغيّر سعر {الصنف} من {القديم} إلى {الجديد}», with «موافق»
- **The amounts (U46):** «قيمة الأصناف» with how many pieces it covers, «رسوم التوصيل» («مجاني» beside the old fee struck through), «تقريب» only when it is not 0, and «المجموع».
  - A line that waits for a decision, other than a new price, is in none of them, and the cart says so.
  - With a code the total is «المجموع قبل الخصم».
  - Before a place is chosen, or when the sum fails, there is no total.
  - Between a change and the server's answer the app counts from the last answer's fee and limits.
- **The button (U45):** «متابعة» with the count and the total, which leads to checkout. A guest signs in at «تأكيد الطلب» (§5.1). When something stops the cart, the button is the way to it, the first of these that holds:

  | What stops it                                                                           | The button                                                            |
  | --------------------------------------------------------------------------------------- | --------------------------------------------------------------------- |
  | Emergency stop, app version, maintenance, platform hours, the restaurant's state (§9.2) | «متابعة», off                                                         |
  | Not delivered to this place                                                             | «تغيير العنوان»                                                       |
  | The restaurant's setup is incomplete                                                    | «مطاعم أخرى»                                                          |
  | Exchange rates missing, no captain near, no connection, the sum failed                  | «إعادة المحاولة»                                                      |
  | No place chosen                                                                         | «تحديد المكان»                                                        |
  | Lines that wait for a decision                                                          | «راجع الصنف» or «راجع {العدد} أصناف», which brings the first in sight |
  | Above the maximum                                                                       | «تعديل السلة», which brings the counters in sight                     |
  | Below the minimum                                                                       | «أضف أصنافاً», which leads to the menu                                 |

- **«أضف أصنافاً أخرى»** after the last line leads to the restaurant's menu.

## 10.2 Minimum order, maximum order and free delivery (U9, U21)

- **Minimum order:** set per restaurant by admins (RA R13), compared with the items value before discounts.
  - Below it: «أضف {المبلغ} لتصل إلى الحد الأدنى ({الحد})», with a progress bar (U9). The cart's button then leads to the menu (§10.1).
- **Maximum order (U21):** the platform's value, or the restaurant's own when an admin set one (AP §9.12.4), compared with the items value before discounts (Q27). Above it the order cannot be sent: the cart and checkout say so (Appendix C), the cart's button leads to its counters, and the server refuses the order.
- **Free delivery:** when the restaurant has a threshold (AP §9.12.3), compared with the items value:
  - below it: «أضف {المبلغ} لتحصل على توصيل مجاني», with a progress bar
  - at or above it: «توصيلك مجاني»
- **In the cart (U49)** one card says it: the fox, one sentence, and one bar with two marks, the minimum and the free delivery. Pressed while something is left to add, it leads to the menu. It is not shown with the minimum reached and no threshold, or where the delivery is free already, and it stands over the button once it is scrolled away. When something stops the order, it says that instead.
- **On the restaurant's page (U41)** one line over the cart says the same, one thing at a time: what is left to the minimum order, then to free delivery, then «توصيلك مجاني». It says nothing of free delivery without a threshold or where the delivery is free already. It counts from what the page knows; the quote decides in the cart.
- None of them is re-checked after the order is placed (AP §9.3.3).

## 10.3 Checkout

The page opens out of the cart's button, which stays in its place (U50). From top to bottom:

1. **What stops the order,** in one card (§10.6).
2. **Address:** a still map with the pin and the estimate on it, «يصل خلال {الحد الأدنى}–{الحد الأعلى} د», the address's name with its icon, its street and landmark, and «تغيير».
   - preselected from the point the customer browsed with: that saved address, or else a saved address within 200 m (fixed) of the point, or else the point itself as an unsaved address to complete (§7.4)
   - the card opens «أين نوصل طلبك؟» (§7.1), with «إضافة عنوان» and «التوصيل إلى موقعي الحالي» (§7). Changing the address here also changes the point used for browsing.
   - the recipient and contact phone, when they are not the account's
3. **Note:**
   - preset chips from Content (AP §9.13, Appendix C). «أرسلوا أدوات طعام» and «لا أحتاج أدوات طعام» take each other's place.
   - a free note to the restaurant and the captain, up to 200 characters (fixed) with the presets. A note with a run of 7 or more digits, also one broken only by spaces, hyphens, dots, parentheses or «+», is refused: «لا تكتب أرقام هواتف في الملاحظة. رقم التواصل يصل إلى الكابتن تلقائياً.» (Q25)
4. **Code** (§10.4).
5. **The receipt:**
   - what the order is made of, closed at first
   - «قيمة الأصناف» (items value)
   - «رسوم التوصيل» (delivery fee), or «مجاني»
   - «الخصم» (discount), with the code
   - «تقريب» (rounding), only when it is not 0 (AP §8.4)
   - «المجموع» (total) in the base currency
   - «سأدفع بـ» with the total in each accepted currency, and «كم سيكون معك؟» (§10.5)
6. **The button:** «تأكيد الطلب — {المجموع}», or what settles the obstacle (§10.6). Over it stands where the order goes and when, or «تدفع نقداً عند الاستلام»: cash on delivery is the only method in V1. A guest reads there that their number is asked for next.

## 10.4 Codes (U11, Q19)

- **Entering:** «أدخل الكود» opens a sheet with the field, «تطبيق» and the list below. Visible and secret codes both work. The server is asked first, and only a code it accepts is applied; a refusal stands under the field, and the code applied before stays (U53).
- **A guest** sees «سجّل الدخول لاستخدام الأكواد» instead (§5.1).
- **«الأكواد المتاحة لك»:** a list of the visible codes this customer is eligible for, and their personal codes (§12.4), marked «كودك الشخصي». Each shows its value, its conditions and its expiry.
- **Suggestion (Q19):** when an eligible code would give a discount, a line shows «لديك كود يوفر عليك {المبلغ}: {الكود}» with «تطبيق».
  - It suggests the code with the largest discount on the current cart.
  - It never applies a code by itself (U11).
- **One code per order** (AP §9.11.1). Applying another replaces it, after a confirmation. «إزالة» removes it.
- **Caps (AP §8.4):** a code never takes the total below 0. When a fixed-amount code is larger than the items value, checkout warns before confirming: «قيمة الكود أكبر من قيمة الأصناف، ولا يُستعاد الفرق».
- **Given back:** a code used on an order that ends rejected, cancelled, or failed without the customer at fault returns to «متاحة» (AP §9.11.1), with «أُعيد الكود {الكود} إلى أكوادك».
- **Validation** is on the server, with every rule in AP §9.11.1. A refused code shows the reason (Appendix C), for example:
  - «هذا الكود للطلب الأول فقط»
  - «أضف {المبلغ} لاستخدام هذا الكود»
- **When a code stops working** between quote and confirmation (for example its daily budget ran out), the quote shows it. The customer confirms again without it, or with another code.

## 10.5 «سأدفع بـ» (U10)

- **Choices:** a row for each accepted currency with the total in it, each rounded by its own rule (AP §8.6), plus «لم أحدد» (not set), which is the default. With one accepted currency there is no question of which.
- **«كم سيكون معك؟» (U54),** optional, once a currency is chosen or when there is only one:
  - «المبلغ تماماً», or one of up to four round sums over the total. They are made of the currency's notes (fixed): 50, 100 and 200 TRY; 5, 10, 20, 50 and 100 USD; 50, 100, 200 and 500 SYP, the new pound (owner, 2026-12-30).
  - a round sum says «ستدفع {المبلغ}. نطلب من الكابتن تجهيز الباقي: {الباقي}», with «حوالي» before the amounts of a currency that is not the base one
  - the amount is let go when the currency changes, or when the total passes it; it is not asked when nothing is due
- **Both are saved on the order.** The captain sees them (CA §9.5) and the panel shows them (AP §9.3.1). The server keeps no amount that is less than what is due, and stops showing one when an edit raises the total above it.
- **They are not binding,** and never refuse an order. The customer can pay in any accepted currency, and the captain records what they actually received (CA §9.7).
- The app remembers the last currency on the device, not the amount.

## 10.6 The quote and the pre-order checks (Q9, Q10)

- **When the app asks for a quote:** every time the cart, the address or the code changes, and on opening checkout.
- **The quote contains:**
  - each line with its current price and availability
  - the items value, the delivery fee, the discount, the rounding and the total
  - the equivalents in each accepted currency
  - the estimate range
  - the minimum-order, maximum-order and free-delivery status
  - the full delivery fee, before the free-delivery threshold
  - a list of problems, each about a line's choices naming the choices that are gone
  - the exchange-rate version
  - a quote version, which changes only when a money line, an equivalent, the exchange rates or a blocking problem changes. A new estimate alone does not change it.
- **Problems that block ordering** show in one card at the top of checkout (U55). The action of the first is also on the page's button. Several stand together as «{العدد} أمور تحتاج إلى قرارك», each with its own action. Scrolled away, the card stands over the button; with several, the button is then «راجعها». The texts are in Appendix C.

  | Check                                                            | Source        |
  | ---------------------------------------------------------------- | ------------- |
  | App version, maintenance                                         | §4.2, §4.7    |
  | «أكمل بياناتك» saved, terms accepted                             | §5.3, §4.7    |
  | Platform hours and emergency stop                                | §4.7          |
  | Account state and the active-order limit                         | §5.5          |
  | Point inside an active zone and inside the restaurant's coverage | §7, §8.2      |
  | Restaurant can take orders, including its maximum active orders  | §9.2, RA §7.4 |
  | Every item and option available, prices accepted                 | §9.3, §10.1   |
  | Minimum order                                                    | §10.2         |
  | Maximum order                                                    | §10.2         |
  | Code valid (otherwise the order can go without it)               | §10.4         |
  | An eligible captain nearby (capacity check)                      | AP §9.12.6    |

- **The capacity check** is part of every quote while `dispatch.capacity_check` is on. A refusal shows «الضغط عالٍ الآن، جرّب بعد دقائق». It is logged as lost demand once per checkout session, which runs from opening checkout until the customer leaves it or places the order (AP §9.12.6).

## 10.7 Placing the order (Q10, Q11)

1. The customer taps «تأكيد الطلب — {المجموع}».
2. The address and the note are checked, also a guest's (U52). What is missing is marked under its field, and the first comes in sight. A position worse than 100 m opens the map (§7.4).
3. A guest signs in here (§5.1), and returns to checkout with the refreshed quote. The far-pin check then runs (§7.5).
4. On the first order only, the notification permission is asked (Q11).
5. **The command** carries the quote version, the address snapshot, the notes, the pay-in currency with the amount the customer will have, the code and an idempotency key.
6. **The server re-runs every check atomically** (AP §1.3 principle 10, RA §7.4). Two customers can never take a restaurant's last place, and a new account can never place two orders at once.
   - **Everything still matches:** the order becomes `placed`, with the quote's exchange rates as its snapshot (AP §8.6). The cart empties, and the app opens the order screen with «أرسلنا طلبك إلى {المطعم}».
   - **The total, a line or an exchange rate changed:** the server refuses, and the app shows the new quote with what changed. The customer confirms again (Q10).
   - **A blocking problem appeared:** the server refuses, and the app shows the problem. The cart stays.
7. **While sending:** «جارٍ إرسال طلبك…». The button cannot be pressed twice, and leaving the screen does not cancel the command.
   - When it takes long: «الاتصال بطيء، وما زلنا نرسل. خروجك من هنا لا يلغي الطلب.»
8. **No answer (U56):** «لم يصلنا رد، وربما وصل طلبك», with «إعادة المحاولة», which sends the same command with the same key. Until it is answered, the order on this page cannot be changed, also when the page or the app is opened again. «طلباتي» stands beside it to look. After 24 hours the command is let go with the cart.
9. **The order is not sent, and the customer can settle it:**
   - The address could not be saved: «إعادة المحاولة», or «أرسل من دون حفظ».
   - A field of the address was refused: «إكمال العنوان».
   - The address is gone or outside the zones now: «تغيير العنوان».
10. **Sent (U57):** the receipt goes up into the fox's hand at the head of the order screen (§11.1).
