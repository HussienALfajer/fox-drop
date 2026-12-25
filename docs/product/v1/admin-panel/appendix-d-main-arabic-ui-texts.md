# Appendix D. Main Arabic UI texts

> Part of the [admin panel spec](README.md) (AP). A bare "§n" here means AP §n.

Added on 2026-12-04 (owner): the panel had no home for its alert, dialog, banner and error texts. The alert names stay in §9.1.3, statuses and outcomes in [Appendix C](appendix-c-arabic-labels-for-statuses-and-outcomes.md) and reason lists in [Appendix B](appendix-b-default-reason-lists.md). Every text here is **proposed** until its screen's slice settles it. `{n}`, `{time}` and similar are placeholders; `{duration}` is minutes or seconds in words («2 د», «40 ث», «دقيقة و42 ثانية»), never a clock-like «2:10», and clock times carry «ص» or «م»; amounts, times and numbers are separate left-to-right runs with Western digits (§4.7).

## D.1 Frame and access

| Where                     | Text                                                                                                                                                                                                   |
| ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Sign-in refused (AD-01)   | «بيانات الدخول غير صحيحة، أو الحساب مقفل مؤقتًا.» · «نسيت كلمة المرور؟ اطلب من المالك رابط إعداد جديد.»                                                                                                |
| Sound gate (AD-04)        | «اضغط لتفعيل صوت التنبيهات» · «التنبيهات الحرجة تُسمع حتى تستلمها. لا يمكن كتمها.» · button «تفعيل الصوت والإشعارات»                                                                                   |
| Idle warning (AD-06)      | «هل ما زلت هنا؟» · «ستنتهي جلستك بعد {duration} دون نشاط. ما تكتبه الآن يبقى محفوظاً.» · «متابعة» · «تسجيل الخروج» (never while the operations room or the alerts page is open with the sound on, D31) |
| Permission page (AD-07)   | «هذه الصفحة ليست ضمن صلاحياتك» · «{page} يفتحها {role} فقط. إن احتجتها في عملك اطلبها من المالك.» · «العودة إلى لوحة التحكم»                                                                           |
| Live channel lost (AD-05) | «انقطع الاتصال بالخادم منذ {duration} — ما تراه من {time} وقد يكون تغيّر. لا تصلك تنبيهات جديدة الآن.» · «نحاول الاتصال…» · «حاول الآن» · «عاد الاتصال»                                                |
| Desktop notification      | «حرج: {alert} · #{order}» · «{restaurant} · منذ {duration} · اضغط للفتح»                                                                                                                               |
| Phone, offline action     | «لم يُسجَّل شيء بعد» · «لم يصل {act} إلى الخادم. أعد المحاولة عند عودة الاتصال.»                                                                                                                       |
| Phone, money action       | «هذا الإجراء على الحاسوب» · «{act} يحتاج معاينة الأثر المالي على شاشة أكبر.» · «أرسل رابط الطلب لحاسوبي»                                                                                               |

## D.2 Alerts, queue and tray

| Where                         | Text                                                                                                             |
| ----------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| Severity words                | «حرج» · «تحذير» · «معلومة» (never colour alone)                                                                  |
| Room queue                    | «يحتاجك الآن» · «الأقرب للتأخر أولاً» · empty: «لا شيء يحتاجك الآن» · «كل الطلبات ضمن الحد»                      |
| Card time                     | «باقٍ {m:ss}» before the limit · «تجاوز {m:ss}» after it (live countdowns keep m:ss)                             |
| Holder                        | «استلمه {name} {time}» · button «استلمته»                                                                        |
| Tray overflow                 | «و{n} أخرى» · all acknowledged: «قيد المعالجة: {n}»                                                              |
| Escalation (owner decision 5) | «لم يُستلم منذ 3 دقائق — أُرسل للمالك على واتساب {time}»                                                         |
| SLA words                     | «ضمن الحد» · «قارب الحد» · «تجاوز الحد»; tickets: «ضمن المهلة · باقٍ {t}» · «قاربت · باقٍ {t}» · «تجاوزت بـ {t}» |
| Empty room at night           | «لا توجد طلبات حية الآن» · «آخر طلب سُلّم {time} · يفتح أول مطعم {time}»                                         |
| OTP sender alert for OPS      | the §9.1.3 alert with «اتصل بالمالك» and the sender state read-only (owner decision 12)                          |

## D.3 Order panel

| Where                 | Text                                                                                                                                                                                                                                                 |
| --------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Header                | «الموعد للزبون {time}» · «المتوقع الآن {time}»                                                                                                                                                                                                       |
| Next step, quiet      | «لا شيء مطلوب الآن. {captain} في الطريق إلى المطعم ويصل نحو {time}.»                                                                                                                                                                                 |
| Next step, no answer  | «المطعم لم يردّ منذ {duration}. اتصل به، أو اقبل عنه إن أكّد بالهاتف.» · «يُلغى الطلب تلقائياً بعد {m:ss} إن لم يردّ أحد.»                                                                                                                           |
| Next step, no captain | «لا كابتن لهذا الطلب منذ {n} دقائق. يجهز الطعام نحو {time}.»                                                                                                                                                                                         |
| Pickup dispute        | «{captain} يقول إنه دفع {a} والمطعم يقول إنه قبض {b}. اتصل بالطرفين ثم أكّد المبلغ الصحيح.» · «لن يُخصم من {captain} شيء حتى تقرر المالية.» · no amount is prefilled; the difference stays pending for the captain («الخلاف على {d} ما زال مفتوحاً») |
| Phone reveal          | «إظهار الرقم» · «سُجّل أنك كشفت الرقم {time}. يُخفى بعد دقيقتين.»                                                                                                                                                                                    |
| Collection pending    | badge «بانتظار تسجيل التحصيل» in «الكابتن وصل» (owner decision 10)                                                                                                                                                                                   |
| Disabled action       | the action stays in «إجراءات» with its reason, e.g. «غير متاح: الطلب مع الكابتن»                                                                                                                                                                     |

## D.4 Money dialogs (AD-58 pattern, owner decision 8)

| Where            | Text                                                                                                                                           |
| ---------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| Preview heading  | «الأثر المالي» · link «عرض القيود»                                                                                                             |
| Per-party lines  | «له» · «عليه» for money; custody after the act: «عهدته بعد هذا الطلب · عليه {a} وله {b}»; a hand-in preview says «يسلّم» · «يستلم» with no tag |
| Notify line      | «سيُبلَّغ: {parties}»                                                                                                                          |
| Confirm button   | names the act and the amount: «تأكيد الإلغاء» · «إقفال بفرق {a}» · «تأكيد القبض {a}» · «تأكيد التسليم»                                         |
| L                | «نحسب الأثر المالي…»                                                                                                                           |
| X                | «لم يُحفظ شيء — لا اتصال. أعد المحاولة.»                                                                                                       |
| K                | «تغيّر الطلب أثناء المعاينة. راجع الأثر الجديد ثم أكّد.»                                                                                       |
| Reason «سبب آخر» | free text required (owner decision 11)                                                                                                         |

## D.5 Cash desk

| Where                | Text                                                                                                                                                                          |
| -------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| No session (XF)      | «الصندوق مقفل» · «لا تسليم ولا صرف قبل فتح الصندوق وعدّ الرصيد الافتتاحي.» · elsewhere: «افتح الصندوق أولاً»                                                                  |
| Captain hand-in      | named «توريد»: «بانتظار التوريد» · «تأكيد التوريد» · «توريد اختياري» (under the limit) · «المتوقع» · «يسلّم للمكتب {a}» · «يستلم من المكتب {b}» · «ما سُلّم فعلاً» · «مطابق.» |
| Draft under an alert | «المسودة محفوظة: {a} مُدخلة من {b} متوقعة. لم يُسجَّل شيء.» · «العودة للتسليم»                                                                                                |
| Blind close, step 1  | «عُدّ ما في الصندوق» · «أدخل ما تعدّه فعلاً. يظهر المتوقع بعد العدّ.» (D30)                                                                                                   |
| Blind close, recount | «العدّ لا يطابق. عُدّ مرة ثانية.» once, without the figure (proposed; settled with its slice; D30)                                                                            |
| Blind close, step 2  | «ناقص {a}» · «زائد {a}» · «مطابق» · «يُفتح فرق للمراجعة عند المالية ({name}).»                                                                                                |
| Blind close, step 3  | «ما يبقى للغد» · the float kept per currency, the rest «للمالك» with a receipt · «إقفال الصندوق وطباعة إيصال التسليم للمالك»                                                  |
| Offboarding blocked  | «لا يمكن إنهاء العمل الآن: على {captain} {lines} في عهدته.»                                                                                                                   |
| Rate check           | «السعر الجديد {new} أعلى من الحالي {old} بنسبة {p}%.» · «يُطبَّق على الطلبات الجديدة فقط.»                                                                                    |

## D.6 Page banners (AM-98, one at a time by this order)

1. «لا اتصال. ما تراه قبل {duration} ولا يُسجَّل شيء الآن.»
2. «الإيقاف الطارئ مفعّل منذ {time}. لا طلبات جديدة.»
3. «صلاحيتك عرض فقط في هذه الصفحة.»
4. «سعر الدولار لم يُحدَّث منذ {h} ساعة (1 $ = {r} ₺).»
5. «الإصدار {v} يسري {day} {time}. الطلبات قبله بالأجر الحالي.»
6. «لديك مسودة لم تُحفظ من {time}.»

## D.7 Lists and export

| Where      | Text                                                                                                                           |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------ |
| Empty list | «لا {items} بعد» + the create button · filtered: «لا نتائج لهذه الفلاتر» + «مسح الفلاتر»                                       |
| Export     | «جارٍ تجهيز الملف… يصلك رابط التنزيل هنا خلال دقيقة.» · «تنزيل» · «انتهت صلاحية الرابط» · «الفترة طويلة. اختر 31 يوماً أو أقل» |
| Map failed | «تعذّر تحميل الخريطة على هذا الجهاز. تعرض القوائم البيانات نفسها.»                                                             |
| Activation | «ناقص {n} بنود. يُفعَّل الزر عند اكتمالها.»                                                                                    |
