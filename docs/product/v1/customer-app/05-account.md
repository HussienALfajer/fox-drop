# 5. Account

> Part of the [customer app spec](README.md) (CU). A bare "§n" here means CU §n.

## 5.1 Guest browsing (U2, Q1)

- **A guest can:**
  - choose a location and see the restaurants that deliver there
  - open restaurant pages and menus, with prices, fees and estimates
  - search
  - vote for an area outside the zones (§7.2)
  - build a cart
- **At checkout** a guest fills the address form for the selected point as an unsaved address (§7.4), and sees the full quote. The code field shows «سجّل الدخول لاستخدام الأكواد».
- **Sign-in is asked for** when the guest:
  - taps «تأكيد الطلب» at checkout (U2)
  - or opens «طلباتي», addresses, «أكوادي», favourites, notifications, a report, or «أبلغ عن سعر مختلف»
  - «طلباتي» and «حسابي» are tabs: a guest stays in the tab and sees an invitation with «تسجيل الدخول» rather than being sent to sign-in; «حسابي» still shows the terms and help without an account (owner, 2026-11-24)
- **After sign-in** the customer returns to where they were:
  - the cart stays as it was
  - the address they filled is kept, and saved if they ticked «احفظ هذا العنوان»
  - at checkout, the quote is refreshed for the account. The customer sees any change, such as the active-order limit or an account block, and taps «تأكيد الطلب» again (Q10)

## 5.2 Sign-in (U3, Q4)

One screen, over the place the guest came from, in three steps: the number, the code, and a moment that says it is done. The fox stands above and shows what is happening; a text always says the same thing. Closing it returns the guest to where they were (the drawing: owner, 2026-12-25).

- **The title says why sign-in is asked**, by the place that asked: «أكّد رقمك وبياناتك ليكتمل طلبك» at checkout, «سجّل الدخول لترى طلباتك» for «طلباتي», and so on. From checkout, a pill at the top shows the restaurant and the total; a short phone hides it.

1. **Phone number:**
   - A mobile of any country (U3). A searchable country picker (Arabic name, English name or calling code, no flags) pins «سوريا +963» and «تركيا +90» first, then the last one used, then the rest in Arabic order. The field starts with the last country used on the device, else the selected point's city's `customer.phone_default_country` (SY or TR), else Syria (owner, 2026-12-25).
   - The field reads a national number with or without its leading 0, a number typed or pasted with `+`, `00` or its calling code (which switches the country), and Arabic-Indic digits; it refuses a landline, a number too short or too long, with the fix in its message. The cases are tested in `packages/core_auth/test/phone-cases.json`.
   - Syrian mobiles have 9 digits after +963 and start with 9; Turkish mobiles have 10 digits after +90 and start with 5.
   - The number is sent and stored in E.164 format; the server refuses anything that is not a mobile.
   - The country's button shows its calling code alone, and a dot stands for each digit still missing. A whole number loses the 0 or the calling code typed before it, so the field shows the number the code goes to. A few digits that are a whole number of another country stay in the chosen one while they may still grow into its number.
   - A country search with no result says what to try: «لا دولة بهذا الاسم أو الرمز. جرّب جزءاً من اسمها بالعربية أو الإنجليزية، أو رمز الاتصال مثل 963.» The search reads all three and only this line can say so (delegated by the owner, 2026-12-25).
2. **Code:**
   - 6 digits (fixed), sent over WhatsApp, the only channel in V1 (`otp.channel_order`, technology-stack §8.3). There is no SMS or voice code.
   - A number without WhatsApp gets «هذا الرقم غير مسجّل على واتساب، اكتب رقماً آخر» and no code is sent.
   - The screen says where the code was sent: «أرسلنا الرمز إلى واتساب على الرقم {الرقم}».
   - The sixth digit submits the code; there is no «تأكيد» button.
   - «إعادة الإرسال» counts down in its place for `otp.resend_after_sec` (60) seconds, then can be tapped; a code that has not come by then has its own line: «لم يصل بعد؟ تأكد أن واتساب يعمل على هذا الرقم».
   - A wrong or expired code empties the cells. A code whose attempts are used up closes them until a new code is sent: «استنفدت محاولات هذا الرمز، اطلب رمزاً جديداً».
   - When our server fails while a code is checked, the digits stay, the cells are not red, and «إعادة المحاولة» checks them again: «تعذّر التحقق الآن بسبب عطل عندنا، وليس في رمزك. حاول مرة أخرى.» The fox is the one of a code we could not send: he stands for every failure of ours, while the others would blame the code or the connection (delegated by the owner, 2026-12-25). No answer at all gets the same button, with the text and the fox of a lost connection.
   - Validity and attempts follow `otp.validity_min` and `otp.max_attempts`; the server tells a code whose attempts are used up (`attempts_used`) from an expired one (`code_expired`), and both ask for a new code. The server limits requests per number, per device and per IP address (AP Appendix A, `otp.*`). Past the daily limit: «تجاوزت عدد المحاولات المسموح، حاول غداً أو تواصل مع الدعم», with the support's phone and WhatsApp. When the day's codes for numbers outside Syria and Turkey are used up: «بلغنا حدّ الرموز اليومي للأرقام خارج سوريا وتركيا. حاول غداً، أو استعمل رقماً سورياً أو تركياً.»
   - The code field accepts paste. On Android the app offers to paste a 6-digit code it finds on the clipboard. SMS auto-fill does not apply to WhatsApp messages.
   - «تعديل الرقم» goes back to step 1.
3. **Done:** «تم التحقق من رقمك» for about 2.4 seconds, with what comes next.
4. **Existing account:** back to where the customer was.
5. **New account:** told that its details come next, then the details screen (§5.3).

## 5.3 New account details (U4, Q2)

One screen, «أكمل بياناتك», as the owner approved it on 2026-12-26:

| Field                    | Rule                                                                                                                                                                                   |
| ------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| «الاسم» first name       | Required. 2 to 30 Arabic or Latin letters of any language written with them («Çiğdem», «José»), with their marks, spaces and «-»; two letters at least                                 |
| «الكنية» last name       | Optional. Same rule                                                                                                                                                                    |
| «الجنس» gender           | Required: «ذكر» or «أنثى»                                                                                                                                                              |
| «تاريخ الميلاد» birthday | Optional. A day before today in Syria, from three wheels (day, month, year). «تم» stays closed until the day is real and past; «إزالة التاريخ» takes it away again. No age check in V1 |
| Terms                    | Required checkbox: «أوافق على الشروط وسياسة الخصوصية», with one link, «اقرأها», to both texts (AP §9.13)                                                                               |

- **Two openings:** when an order waits at checkout, «خطوة أخيرة، ليصل طلبك باسمك», the button «حفظ والعودة إلى الطلب» and the restaurant with the total at the top (hidden on a short phone and while something is wrong). From anywhere else, «خطوة أخيرة ليكتمل حسابك» and «حفظ». After the save the customer is back where they were.
- **No closing button** (owner, 2026-12-26). An app stopped here asks again when it opens.
- **The fox** holds a board: «اسمك؟», then the name as it is typed, with the last name under it when there is room.
- **What is wrong** is said at the first «حفظ», each under its place, and then follows what is typed: «اكتب اسمك», «الاسم: حروف فقط، من 2 إلى 30», «الكنية: حروف فقط، من 2 إلى 30», «اختر الجنس», «وافق على الشروط لتتابع». For a day that its month does not have: «لا يوجد يوم {اليوم} في {الشهر} {السنة}»; for one that is not past: «اختر تاريخاً قبل اليوم».
- **A save that fails** loses nothing typed and says which of the two it was: no answer from the server, «تعذّر الاتصال بالخادم، حاول مرة أخرى», with the fox of a lost connection; or our own failure, «لم تُحفظ بياناتك بسبب عطل عندنا. حاول مرة أخرى.», with a red badge on his board.
- **The customer is told who does not see them:** «الجنس وتاريخ الميلاد لا يظهران للمطعم ولا للكابتن».

- **No order without them (owner, 2026-12-23):** the server refuses an order until this screen is saved (§10.6).
- **Who sees what (Q2):**
  - The restaurant sees the first name (RA §8.4).
  - The captain sees the first and last name, or the recipient's name (Q5).
  - Gender and birthday appear only in the admin panel (AP §9.8). They feed the customer report (AP §9.17), and birthday offers come in V4.
- The customer can edit these fields later in «حسابي» (§13).

## 5.4 Sessions and devices (Q3)

- A session lasts until sign-out. It uses refresh tokens and does not expire with inactivity.
- A customer may be signed in on several devices. Order pushes and the door ping reach every signed-in device.
- Blocking or closing an account in the panel applies at once on every device.
- **Phone number changes:** «لتغيير رقمك تواصل مع الدعم». OPS change it in the panel (AP §9.8 «تغيير الرقم»). Every session ends, and the customer signs in again with the new number.
- **Lost or sold phone:** «تسجيل الخروج من كل الأجهزة» in «حسابي» (§13), or support does it from the panel (AP §9.8). Active orders are not affected.

## 5.5 Account states (AP §8.8, Q21)

| State                                   | What the app shows                                                                                                                             | Browse | Order                          |
| --------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- | ------ | ------------------------------ |
| Active, at the active-order limit (D23) | At checkout: «يمكنك طلب واحد في كل مرة حتى يكتمل طلبك الحالي» for a new account, or «وصلت إلى الحد الأقصى للطلبات الجارية» for a trusted one   | Yes    | Not until an active order ends |
| «موقوف حتى مراجعة الدعم» (review stop)  | Banner: «حسابك موقوف حتى مراجعة فريق الدعم», with call and WhatsApp buttons                                                                    | Yes    | No                             |
| «محظور» for a duration                  | Banner: «حسابك محظور حتى {التاريخ}: {السبب}»                                                                                                   | Yes    | No                             |
| «محظور» until further notice            | Banner: «حسابك محظور: {السبب}. تواصل مع الدعم.»                                                                                                | Yes    | No                             |
| «محظور» until dues are paid             | Banner: «عليك {المبلغ} لـ FOX DROP. ادفعه في المكتب ليُفك الحظر تلقائياً.» A sheet shows the office location on a map and its hours (AP §9.12.1) | Yes    | No                             |
| «مغلق» (closed)                         | Signed out on every device. Signing in again with the same number creates a new account, linked to the closed one (AP §8.8)                    | —      | —                              |

- On the home, one of these shows at a time (§6.2): the block before the dues, and the dues before the review stop. The dues are said short there, «حسابك محظور لأن عليك {المبلغ} لـ FOX DROP», with «التفاصيل», which opens the sheet with the whole text.
- The customer-facing reason comes from the block reason list (AP Appendix B), mapped in Appendix C.
- Trust itself, «موثوق», is not shown to the customer. Only its effect on the limit is shown.

## 5.6 Closing the account (AP D19, Q20)

1. «حسابي» → «حذف الحساب».
2. An explanation:
   - you will not be able to sign in
   - your codes and favourites will be lost
   - your data is handled as the privacy policy says (AP §13 item 6)
3. A fresh code sent to the phone (Q20).
4. The account becomes «مغلق», and the app signs out on every device.

- **Not possible with an active order:** «لا يمكن حذف الحساب أثناء وجود طلب جارٍ». Admins cannot close it during an active order either (AP §8.8).
- **Unpaid dues** do not prevent closing. They carry over to any new account on the same number (AP §8.8).
